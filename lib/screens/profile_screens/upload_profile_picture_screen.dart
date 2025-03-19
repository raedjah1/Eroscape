import 'package:flutter/material.dart';
import 'package:pov/screens/authentication_screens/HashTagScreen.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:provider/provider.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'dart:io';
import 'dart:async'; // Add import for Timer
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:flutter/services.dart';

class UploadProfilePictureScreen extends StatefulWidget {
  const UploadProfilePictureScreen({super.key});

  @override
  State<UploadProfilePictureScreen> createState() => _UploadProfilePictureScreenState();
}

class _UploadProfilePictureScreenState extends State<UploadProfilePictureScreen> {
  // Form state
  final TextEditingController _usernameController = TextEditingController();
  bool _isUsernameAvailable = false;
  bool _isCheckingUsername = false;
  DateTime? _selectedDate;
  
  // API and data state
  late APIIntegrationService _apiService;
  File? _profilePicture;
  File? _profileBanner;
  String? _currentProfilePic;
  String? _currentBannerPic;
  
  // UI state
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _errorMessage;
  Timer? _debounce;

  // Constants
  static const int maxImageSize = 5 * 1024 * 1024; // 5MB
  static const List<String> allowedImageTypes = ['jpg', 'jpeg', 'png'];

  @override
  void initState() {
    super.initState();
    // Delay initialization to ensure context is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  Future<void> _initializeData() async {
    try {
      setState(() {
        _isInitializing = true;
        _errorMessage = null;
      });

      _apiService = Provider.of<APIIntegrationService>(context, listen: false);
      await _fetchUserProfile();
      
      setState(() {
        _isInitializing = false;
      });
    } catch (error) {
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Failed to initialize: $error';
      });
    }
  }

  Future<void> _fetchUserProfile() async {
    try {
      final profileData = await _apiService.profileService.getUserProfile();
      
      if (profileData.containsKey('profile_picture_url')) {
        setState(() {
          _currentProfilePic = profileData['profile_picture_url'];
        });
      }

      if (profileData.containsKey('cover_picture_url')) {
        setState(() {
          _currentBannerPic = profileData['cover_picture_url'];
        });
      }
      
      // If username exists, pre-populate it
      if (profileData.containsKey('username') && 
          profileData['username'] != null && 
          profileData['username'].toString().isNotEmpty) {
        setState(() {
          _usernameController.text = profileData['username'];
          // Consider username available initially if it's already set
          _isUsernameAvailable = true;
        });
      }
    } catch (error) {
      setState(() {
        _errorMessage = 'Failed to fetch profile: $error';
      });
    }
  }

  void _showDatePickerBottomSheet() {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final minYear = now.year - 100; // Allow ages up to 100 years
    final maxYear = now.year - 13; // Minimum age is 13 (common practice)
    
    // Default to 18 years ago if not set yet
    final initialDate = _selectedDate ?? DateTime(now.year - 18, now.month, now.day);
    int selectedYear = initialDate.year;
    int selectedMonth = initialDate.month;
    int selectedDay = initialDate.day;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            // Function to update the date and ensure it's valid
            void updateDate({int? year, int? month, int? day}) {
              if (year != null) selectedYear = year;
              if (month != null) selectedMonth = month;
              if (day != null) selectedDay = day;
              
              // Make sure the day is valid for the selected month/year
              final daysInMonth = DateTime(selectedYear, selectedMonth + 1, 0).day;
              if (selectedDay > daysInMonth) {
                selectedDay = daysInMonth;
              }
            }
            
            return Container(
              padding: const EdgeInsets.all(20),
              height: MediaQuery.of(context).size.height * 0.6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      LocalizedText(
                        AppStrings.dateOfBirth,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedDate = DateTime(selectedYear, selectedMonth, selectedDay);
                          });
                          Navigator.pop(context);
                        },
                        child: Text(
                          'Done',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'This won\'t be part of your public profile.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Year picker
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Year',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 60,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: selectedYear,
                            isExpanded: true,
                            icon: Icon(Icons.arrow_drop_down, color: theme.colorScheme.primary),
                            dropdownColor: theme.colorScheme.surface,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            items: List.generate(
                              maxYear - minYear + 1,
                              (index) => DropdownMenuItem(
                                value: maxYear - index,
                                child: Text(
                                  (maxYear - index).toString(),
                                  style: TextStyle(
                                    color: theme.colorScheme.onSurface,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                setModalState(() {
                                  updateDate(year: value);
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Month picker
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Month',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 60,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: selectedMonth,
                            isExpanded: true,
                            icon: Icon(Icons.arrow_drop_down, color: theme.colorScheme.primary),
                            dropdownColor: theme.colorScheme.surface,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            items: List.generate(
                              12,
                              (index) => DropdownMenuItem(
                                value: index + 1,
                                child: Text(
                                  _getMonthName(index + 1),
                                  style: TextStyle(
                                    color: theme.colorScheme.onSurface,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                setModalState(() {
                                  updateDate(month: value);
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Day picker
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Day',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 60,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: selectedDay,
                            isExpanded: true,
                            icon: Icon(Icons.arrow_drop_down, color: theme.colorScheme.primary),
                            dropdownColor: theme.colorScheme.surface,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            items: List.generate(
                              DateTime(selectedYear, selectedMonth + 1, 0).day,
                              (index) => DropdownMenuItem(
                                value: index + 1,
                                child: Text(
                                  (index + 1).toString(),
                                  style: TextStyle(
                                    color: theme.colorScheme.onSurface,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                setModalState(() {
                                  updateDate(day: value);
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  String _getFormattedBirthdate() {
    if (_selectedDate == null) return AppStrings.selectDateOfBirth;
    
    final day = _selectedDate!.day;
    final month = _getMonthName(_selectedDate!.month);
    final year = _selectedDate!.year;
    
    return '$month $day, $year';
  }

  Future<void> _checkUsernameAvailability(String username) async {
    // Don't check empty usernames
    if (username.isEmpty) {
      setState(() {
        _isUsernameAvailable = false;
        _isCheckingUsername = false;
      });
      return;
    }

    setState(() {
      _isCheckingUsername = true;
    });

    try {
      final isAvailable = await _apiService.profileService.checkUsernameAvailability(username);

      if (mounted) {
        setState(() {
          _isUsernameAvailable = isAvailable;
          _isCheckingUsername = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _isUsernameAvailable = false;
          _isCheckingUsername = false;
          _errorMessage = 'Failed to check username: $error';
        });
      }
    }
  }

  String _getUsernameErrorMessage() {
    final username = _usernameController.text;
    
    if (username.isEmpty) {
      return '';
    } else if (username.length < 4 || username.length > 25) {
      return AppStrings.usernameLengthInvalid;
    } else if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
      return AppStrings.usernameInvalid;
    } else if (!_isUsernameAvailable) {
      return AppStrings.usernameTaken;
    }
    return '';
  }

  bool _isUsernameValid() {
    return _usernameController.text.isNotEmpty &&
           _isUsernameAvailable &&
           !_isCheckingUsername &&
           _getUsernameErrorMessage().isEmpty;
  }

  bool _canProceed() {
    // User must have a valid username and at least a profile picture
    return _isUsernameValid() &&
           (_profilePicture != null || _currentProfilePic != null) &&
           !_isLoading;
  }

  Future<void> _uploadUserDetails() async {
    // Double-check validation before proceeding
    if (!_isUsernameValid()) {
      setState(() {
        _errorMessage = AppStrings.pleaseEnterValidUsername;
      });
      return;
    }

    // Check if we have at least a profile picture or an existing one
    if (_profilePicture == null && _currentProfilePic == null) {
      setState(() {
        _errorMessage = AppStrings.pleaseSelectProfilePicture;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // First update profile picture and username
      await _apiService.profileService.updateProfilePicAndUsername(
        _profilePicture?.path, 
        _usernameController.text, 
        _selectedDate, 
        'O' // Default to 'Other' since we don't ask for gender
      );

      // If we have a banner image, update it too
      if (_profileBanner != null) {
        // Use the profile service to update user details with the banner
        await _apiService.profileService.updateUserDetails(
          _usernameController.text,
          "", // No bio needed for initial setup
          null, // Profile pic already uploaded
          _profileBanner
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: LocalizedText(AppStrings.profileDetailsUpdated)),
        );

        // Navigate to the next screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HashtagScreen(apiService: _apiService)),
        );
      }
    } catch (error) {
      if (mounted) {
        String errorMsg = error.toString();
        
        setState(() {
          _isLoading = false;
          
          // Handle specific error types
          if (errorMsg.contains('413') || errorMsg.contains('Too Large')) {
            _errorMessage = AppStrings.imageTooLarge;
          } else {
            _errorMessage = '${AppStrings.errorUpdatingProfile}: $error';
          }
        });
      }
    }
  }

  // UI Components
  Widget _buildUsernameField() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(
          AppStrings.username,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyMedium',
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: _usernameController.text.isNotEmpty && !_isUsernameValid()
                ? Border.all(color: Colors.red, width: 1)
                : null,
          ),
          child: TextFormField(
            controller: _usernameController,
            onChanged: (value) {
              if (_debounce?.isActive ?? false) _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 500), () {
                _checkUsernameAvailability(value);
              });
            },
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              border: InputBorder.none,
              hintText: AppStrings.pickUsername,
              hintStyle: TextStyle(
                fontFamily: 'GilroyMedium',
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withOpacity(0.45),
              ),
              suffixIcon: _usernameController.text.isNotEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _buildSuffixIcon(),
                    )
                  : null,
            ),
            style: TextStyle(color: theme.colorScheme.onSurface),
            inputFormatters: [
              // Limit to alphanumeric and underscore characters
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_]')),
            ],
          ),
        ),
        if (_usernameController.text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 16),
            child: Text(
              _getUsernameErrorMessage(),
              style: TextStyle(
                color: _isUsernameValid() ? Colors.green : Colors.red,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
  
  @override
  void dispose() {
    _debounce?.cancel();
    _usernameController.dispose();
    super.dispose();
  }

  Widget _buildSuffixIcon() {
    if (_isCheckingUsername) {
      return const SizedBox(
        height: 20,
        width: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.0,
        ),
      );
    } else if (_isUsernameAvailable && _getUsernameErrorMessage().isEmpty) {
      return const Icon(Icons.check_circle, color: Colors.green, size: 20);
    } else {
      return const Icon(Icons.cancel, color: Colors.red, size: 20);
    }
  }

  Widget _buildDateField() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(
          AppStrings.dateOfBirth,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyMedium',
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _showDatePickerBottomSheet(),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _getFormattedBirthdate(),
                  style: TextStyle(
                    fontFamily: 'GilroyMedium',
                    fontSize: 16,
                    color: _selectedDate != null
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurface.withOpacity(0.45),
                  ),
                ),
                Icon(
                  Icons.event,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorWidget() {
    return _errorMessage != null && _errorMessage!.isNotEmpty
        ? Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          )
        : const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (_isInitializing) {
      return Scaffold(
        backgroundColor: theme.colorScheme.surface,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Center(
                  child: LocalizedText(
                    AppStrings.setUpProfile,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.normal,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                
                // Error message if any
                _buildErrorWidget(),
                if (_errorMessage != null) const SizedBox(height: 24),
                
                // Profile banner selection
                UploadImageItem(
                  label: AppStrings.profileBanner,
                  defaultThumbnailUrl: _currentBannerPic,
                  onImageSelected: (File? image, String? _) {
                    setState(() {
                      _profileBanner = image;
                      _errorMessage = null; // Clear error when user takes action
                    });
                  },
                  isBanner: true,
                ),
                const SizedBox(height: 24),
                
                // Profile picture selection
                UploadImageItem(
                  label: AppStrings.chooseProfilePic,
                  defaultThumbnailUrl: _currentProfilePic,
                  onImageSelected: (File? image, String? _) {
                    setState(() {
                      _profilePicture = image;
                      _errorMessage = null; // Clear error when user takes action
                    });
                  },
                  isBanner: false,
                ),
                const SizedBox(height: 24),
                
                // Form fields
                _buildUsernameField(),
                const SizedBox(height: 24),
                _buildDateField(),
                const SizedBox(height: 36),
                
                // Submit button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _canProceed() ? _uploadUserDetails : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      disabledBackgroundColor: theme.colorScheme.primary.withOpacity(0.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shadowColor: Colors.black.withOpacity(0.25),
                      elevation: 4,
                    ),
                    child: _isLoading
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(color: Colors.white),
                              ),
                              SizedBox(width: 12),
                              LocalizedText(
                                AppStrings.saving,
                                style: TextStyle(
                                  fontFamily: 'GilroyBold',
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          )
                        : LocalizedText(
                            AppStrings.letsGo,
                            style: TextStyle(
                              fontFamily: 'GilroyBold',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Skip button
                Center(
                  child: TextButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            showDialog(
                              context: context,
                              builder: (BuildContext context) {
                                return AlertDialog(
                                  title: LocalizedText(AppStrings.skipProfileSetup),
                                  content: LocalizedText(
                                      AppStrings.skipProfileSetupMessage),
                                  actions: [
                                    TextButton(
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                      },
                                      child: LocalizedText(AppStrings.cancel),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(
                                              builder: (context) => HashtagScreen(apiService: _apiService)),
                                        );
                                      },
                                      child: LocalizedText(AppStrings.skipForNow),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                    child: LocalizedText(
                      AppStrings.skipForNow,
                      style: TextStyle(
                        fontFamily: 'GilroyMedium',
                        fontSize: 16,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
