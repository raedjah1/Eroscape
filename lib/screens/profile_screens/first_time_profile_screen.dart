import 'package:flutter/material.dart';
import 'package:pov/widgets/form/GeneralTextFormField.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart'; 
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:pov/services/navigation_service.dart';
import 'package:pov/screens/profile_screens/choose_interests.dart';

class FirstTimeProfileScreen extends StatefulWidget {
  final bool isCreatorMode;
  
  const FirstTimeProfileScreen({
    super.key, 
    this.isCreatorMode = false
  });

  @override
  _FirstTimeProfileScreenState createState() => _FirstTimeProfileScreenState();
}

class _FirstTimeProfileScreenState extends State<FirstTimeProfileScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  File? _profilePicture;
  bool _isUsernameAvailable = true;
  bool _isCheckingUsername = false;
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _selectedGender;
  DateTime? _selectedDate;
  final Map<String, String> _genderOptions = {
    'Male': 'M',
    'Female': 'F',
    'Other': 'O'
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _initializeData();
      setState(() {
        _isInitializing = false;
      });
    });
  }

  Future<void> _initializeData() async {
    final profileProvider =
        Provider.of<ProfileProvider>(context, listen: false);

    if (!profileProvider.isInitialized) {
      await profileProvider.refreshAllData();
    }

    setState(() {
      _usernameController.text = profileProvider.username ?? '';
      _bioController.text = profileProvider.bio ?? '';
    });
  }

  Future<void> _checkUsernameAvailability(String username) async {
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
      final profileProvider =
          Provider.of<ProfileProvider>(context, listen: false);
      final isAvailable =
          await profileProvider.checkUsernameAvailability(username);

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
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error checking username: $error')),
        );
      }
    }
  }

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
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextFormField(
            controller: _usernameController,
            onChanged: _checkUsernameAvailability,
            decoration: InputDecoration(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              border: InputBorder.none,
              hintText: AppStrings.pickAUsername,
              hintStyle: TextStyle(
                fontFamily: 'GilroyMedium',
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withOpacity(0.45),
              ),
              suffixIcon: _usernameController.text.isNotEmpty &&
                      _getUsernameErrorMessage().isEmpty
                  ? Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _buildSuffixIcon(),
                    )
                  : null,
            ),
            style: TextStyle(color: theme.colorScheme.onSurface),
          ),
        ),
        if (_usernameController.text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 16),
            child: Text(
              _getUsernameErrorMessage(),
              style: TextStyle(
                color: _isUsernameAvailable ? Colors.green : Colors.red,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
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
    } else if (_isUsernameAvailable) {
      return const Icon(Icons.check_circle, color: Colors.green, size: 20);
    } else {
      return const Icon(Icons.cancel, color: Colors.red, size: 20);
    }
  }

  String _getUsernameErrorMessage() {
    if (_usernameController.text.length < 4 ||
        _usernameController.text.length > 25) {
      return AppStrings.usernameLengthInvalid;
    } else if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(_usernameController.text)) {
      return AppStrings.usernameInvalid;
    } else if (!_isUsernameAvailable) {
      return AppStrings.usernameTaken;
    }
    return '';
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
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _selectDate(context),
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
                  _selectedDate != null
                      ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                      : AppStrings.selectDateOfBirth,
                  style: TextStyle(
                    fontFamily: 'GilroyMedium',
                    fontSize: 16,
                    color: _selectedDate != null
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurface.withOpacity(0.45),
                  ),
                ),
                Icon(
                  Icons.calendar_today,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)), // Default to 18 years ago
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).colorScheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Widget _buildGenderDropdown() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(
          AppStrings.gender,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyMedium',
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _selectedGender,
          decoration: InputDecoration(
            filled: true,
            fillColor: theme.colorScheme.onSurface.withOpacity(0.1),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontFamily: 'GilroyMedium',
          ),
          dropdownColor: theme.colorScheme.surface,
          hint: LocalizedText(
            AppStrings.selectGender,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.45),
              fontFamily: 'GilroyMedium',
            ),
          ),
          items: [
            DropdownMenuItem(value: 'M', child: LocalizedText(AppStrings.male)),
            DropdownMenuItem(value: 'F', child: LocalizedText(AppStrings.female)),
            DropdownMenuItem(value: 'O', child: LocalizedText(AppStrings.other)),
          ],
          onChanged: (value) {
            setState(() {
              _selectedGender = value;
            });
          },
        ),
      ],
    );
  }

  Future<void> _saveProfile() async {
    // Validate all required fields
    if (_usernameController.text.isEmpty || !_isUsernameAvailable || _isCheckingUsername) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LocalizedText(AppStrings.pleaseEnterValidUsername)),
      );
      return;
    }

    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LocalizedText(AppStrings.pleaseSelectDateOfBirth)),
      );
      return;
    }

    if (_selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: LocalizedText(AppStrings.pleaseSelectGender)),
      );
      return;
    }

    // Calculate age to ensure user is at least 13 years old
    final now = DateTime.now();
    final age = now.year - _selectedDate!.year - 
        (now.month > _selectedDate!.month || 
        (now.month == _selectedDate!.month && now.day >= _selectedDate!.day) ? 0 : 1);
    
    if (age < 13) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You must be at least 13 years old to use this app.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      final apiService = Provider.of<APIIntegrationService>(context, listen: false);
      
      // First update the basic profile info using ProfileProvider
      final basicInfoUpdated = await profileProvider.updateUserDetails(
        _usernameController.text,
        _bioController.text,
        _profilePicture,
        null, // No banner for first time
      );

      // Then update the date of birth and gender using the direct service if needed
      if (_selectedDate != null || _selectedGender != null) {
        await apiService.profileService.updateProfilePicAndUsername(
          _profilePicture?.path, 
          _usernameController.text,
          _selectedDate,
          _selectedGender ?? 'O',
        );
      }

      // Save user mode
      final prefs = await SharedPreferences.getInstance();
      final userMode = widget.isCreatorMode ? 'creator' : 'spectator';
      await prefs.setString('user_mode', userMode);
      
      // Save timestamp of profile update
      await prefs.setInt('last_profile_update_time', DateTime.now().millisecondsSinceEpoch);
      
      // Set up both account types regardless of selected mode
      try {
        // First, ensure the user's chosen mode is set up
        if (widget.isCreatorMode) {
          // If user chose creator mode, first set it up
          await profileProvider.loadCreator();
          // Then also set up spectator account in the background
          await profileProvider.loadSpectator();
        } else {
          // If user chose spectator mode, first set it up
          await profileProvider.loadSpectator();
          // Then try to create a creator account with default settings
          try {
            await profileProvider.createCreatorAccount(5.99); // Default subscription price
          } catch (e) {
            // Non-critical error, just log it and continue
            print('Non-critical error creating creator account during first-time setup: $e');
          }
        }
        
        // Restore the user's chosen mode after setting up both account types
        await prefs.setString('user_mode', userMode);
        if (widget.isCreatorMode) {
          await profileProvider.loadCreator();
        } else {
          await profileProvider.loadSpectator();
        }
      } catch (e) {
        // This is non-critical, so just log it
        print('Error setting up both account types during profile setup: $e');
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: LocalizedText(AppStrings.profileUpdated)),
        );

        // Modified navigation: Instead of going to home/creator screen,
        // navigate to the interests selection screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const ChooseInterestsScreen(isFirstTimeSetup: true),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating profile: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: LocalizedText(
          AppStrings.setupYourProfile,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontFamily: 'GilroyBold',
          ),
        ),
      ),
      body: _isInitializing
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  LocalizedText(
                    AppStrings.loadingProfileData,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontFamily: 'GilroyMedium',
                    ),
                  ),
                ],
              ),
            )
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Optional profile picture upload
                    UploadImageItem(
                      label: AppStrings.profilePicture,
                      defaultThumbnailUrl: null, // No default picture for new users
                      onImageSelected: (File? image, String? _) {
                        setState(() {
                          _profilePicture = image;
                        });
                      },
                      isBanner: false,
                    ),
                    const SizedBox(height: 24),
                    
                    // Username field
                    _buildUsernameField(),
                    const SizedBox(height: 24),
                    
                    // Bio field
                    LocalizedText(
                      AppStrings.bio,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontFamily: 'GilroyMedium',
                      ),
                    ),
                    const SizedBox(height: 8),
                    GeneralTextFormField(
                      TextController: _bioController,
                      hintText: AppStrings.enterYourBio,
                      radius: 8,
                      maxLines: 3,
                      maxLength: 250,
                    ),
                    const SizedBox(height: 24),
                    
                    // Date of birth
                    _buildDateField(),
                    const SizedBox(height: 24),
                    
                    // Gender
                    _buildGenderDropdown(),
                    const SizedBox(height: 32),
                    
                    // Save button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                            ? CircularProgressIndicator(color: Colors.white)
                            : LocalizedText(
                                AppStrings.saveAndContinue,
                                style: TextStyle(
                                  fontFamily: 'GilroyBold',
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: LocalizedText(
                          AppStrings.profileSetupRequired,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                            fontFamily: 'GilroyMedium',
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    
                    // TESTING ONLY: Quick Skip Button 
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: OutlinedButton(
                        onPressed: () {
                          // Skip validation and profile saving, just navigate to interests screen
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ChooseInterestsScreen(isFirstTimeSetup: true),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'TESTING: Skip to Interests Screen',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
} 