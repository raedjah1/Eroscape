import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/screens/authentication_screens/HashTagScreen.dart';
import 'package:provider/provider.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'dart:io';
import 'dart:async';
import 'package:pov/widgets/form/UploadImageItem.dart';

class UploadProfilePictureScreen extends StatefulWidget {
  const UploadProfilePictureScreen({super.key});

  @override
  _UploadProfilePictureScreenState createState() =>
      _UploadProfilePictureScreenState();
}

class _UploadProfilePictureScreenState
    extends State<UploadProfilePictureScreen> {
  bool _isUploading = false;
  File? _profilePicture;
  String? _currentProfilePic;
  APIIntegrationService? apiService;
  DateTime? _selectedDate;
  String? _selectedGender;
  final Map<String, String> _genderOptions = {
    'Male': 'M',
    'Female': 'F',
    'Other': 'O'
  };

  // Add constants for image validation
  static const int maxImageSize = 5 * 1024 * 1024; // 5MB
  static const List<String> allowedImageTypes = ['jpg', 'jpeg', 'png'];

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _fetchUserProfile();
  }

  void _initializeServices() {
    apiService = APIIntegrationService();
  }

  Future<void> _fetchUserProfile() async {
    print('Fetching user profile...');
    if (apiService != null) {
      final profileData = await apiService!.profileService.getUserProfile();
      if (profileData.containsKey('profile_picture_url')) {
        apiService?.profilePicUrl = profileData['profile_picture_url'];

        setState(() {
          _currentProfilePic = profileData['profile_picture_url'];
        });
      } else {
        print('Failed to fetch profile picture URL.');
      }
    } else {
      print('APIIntegrationService is not initialized.');
    }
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

  Widget _buildDateField() {
    final theme = Theme.of(context);
    return GestureDetector(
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
                  : 'Select Date of Birth',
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
    );
  }

  Widget _buildGenderDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedGender,
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFF343434),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      style: const TextStyle(
        color: Colors.white,
        fontFamily: 'GilroyMedium',
      ),
      dropdownColor: const Color(0xFF343434),
      hint: const Text(
        'Select gender',
        style: TextStyle(
          color: Colors.white54,
          fontFamily: 'GilroyMedium',
        ),
      ),
      items: const [
        DropdownMenuItem(value: 'M', child: Text('Male')),
        DropdownMenuItem(value: 'F', child: Text('Female')),
        DropdownMenuItem(value: 'O', child: Text('Other')),
      ],
      onChanged: (value) {
        setState(() {
          _selectedGender = value;
        });
      },
    );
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
      final apiService =
          Provider.of<APIIntegrationService>(context, listen: false);
      final isAvailable =
          await apiService.profileService.checkUsernameAvailability(username);

      setState(() {
        _isUsernameAvailable = isAvailable;
        _isCheckingUsername = false;
      });
    } catch (error) {
      setState(() {
        _isUsernameAvailable = false;
        _isCheckingUsername = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error checking username availability: $error')),
      );
    }
  }

  final TextEditingController _usernameController = TextEditingController();
  bool _isUsernameAvailable = false;
  bool _isCheckingUsername = false;

  Widget _buildUsernameField() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
              hintText: 'Pick a Username',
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
      return 'Username should be between 4 - 25 characters';
    } else if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(_usernameController.text)) {
      return 'Username can only consist of letters, numbers and underscore';
    } else if (!_isUsernameAvailable) {
      return 'Username is taken';
    }
    return '';
  }

  Future<void> _uploadUserDetails(String username) async {
    if (_profilePicture != null || _currentProfilePic != null) {
      setState(() {
        _isUploading = true;
      });

      try {
        final apiService =
            Provider.of<APIIntegrationService>(context, listen: false);

        await apiService.profileService
            .updateProfilePicAndUsername(_profilePicture?.path, username, _selectedDate, _selectedGender ?? 'O');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Profile details updated successfully!')),
          );

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => HashtagScreen(apiService: apiService)),
          );
        }
      } catch (error) {
        if (mounted) {
          // Check if the error is related to file size
          final String errorMsg = error.toString();
          if (errorMsg.contains('413') || errorMsg.contains('Too Large')) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('The image file is too large. Please choose a smaller image or try again with a lower resolution.'),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 5),
              )
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error updating profile details: $error')),
            );
          }
        }
      } finally {
        if (mounted) {
          setState(() {
            _isUploading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final apiService = Provider.of<APIIntegrationService>(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 48.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Set Up Your Profile",
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),
                UploadImageItem(
                  label: "Choose Your Profile Pic",
                  defaultThumbnailUrl: _currentProfilePic,
                  onImageSelected: (File? image, String? _) {
                    print('Profile Picture Selected: ${image?.path}');
                    setState(() {
                      _profilePicture = image;
                    });
                  },
                  isBanner: false,
                ),
                const SizedBox(height: 40),
                if (_isUploading)
                  Column(
                    children: [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.primary),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Uploading...',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: theme.colorScheme.onSurface),
                      ),
                    ],
                  ),
                const SizedBox(height: 40),
                _buildUsernameField(),
                const SizedBox(height: 20),
                _buildDateField(),
                const SizedBox(height: 20),
                _buildGenderDropdown(),
                const SizedBox(height: 40),
                if (_getUsernameErrorMessage() == '' &&
                    ((_profilePicture != null) ||
                        _currentProfilePic != null) &&
                    _isUsernameAvailable &&
                    !_isCheckingUsername)
                  SizedBox(
                    width: double.infinity,
                    height: 64,
                    child: ElevatedButton(
                      onPressed: (_isUploading)
                          ? null
                          : () {
                              _uploadUserDetails(_usernameController.text);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shadowColor: Colors.black.withOpacity(0.25),
                        elevation: 4,
                      ),
                      child: _isUploading
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(color: Colors.white),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Saving...',
                                  style: TextStyle(
                                    fontFamily: 'GilroyBold',
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            )
                          : const Text(
                              'Let\'s Go!',
                              style: TextStyle(
                                fontFamily: 'GilroyBold',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: _isUploading
                      ? null
                      : () {
                          showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: const Text('Skip Profile Setup?'),
                                content: const Text(
                                    'You can complete your profile later, but having a username and profile picture helps others recognize you.'),
                                actions: [
                                  TextButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                    },
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      final apiService =
                                          Provider.of<APIIntegrationService>(context, listen: false);
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                            builder: (context) => HashtagScreen(apiService: apiService)),
                                      );
                                    },
                                    child: const Text('Skip for now'),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                  child: Text(
                    'Skip for now',
                    style: TextStyle(
                      fontFamily: 'GilroyMedium',
                      fontSize: 16,
                      color: theme.colorScheme.primary,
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
