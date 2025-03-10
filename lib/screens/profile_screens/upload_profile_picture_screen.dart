import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pov/screens/authentication_screens/HashTagScreen.dart';
import 'package:provider/provider.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'dart:io';
import 'dart:async';

class UploadProfilePictureScreen extends StatefulWidget {
  const UploadProfilePictureScreen({super.key});

  @override
  _UploadProfilePictureScreenState createState() =>
      _UploadProfilePictureScreenState();
}

class _UploadProfilePictureScreenState
    extends State<UploadProfilePictureScreen> {
  bool _isUploading = false;
  bool _isPickingImage = false;
  String? _selectedImagePath;
  String? _currentProfilePic;
  APIIntegrationService? apiService;
  final _imagePicker = ImagePicker();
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

  Future<bool> _validateImage(File imageFile) async {
    // Check file size
    final size = await imageFile.length();
    if (size > maxImageSize) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image size should be less than 5MB')),
        );
      }
      return false;
    }

    // Check file type
    final extension = imageFile.path.split('.').last.toLowerCase();
    if (!allowedImageTypes.contains(extension)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Only JPG and PNG images are allowed')),
        );
      }
      return false;
    }

    return true;
  }

  Future<void> _pickImage() async {
    // Prevent multiple simultaneous picks
    if (_isPickingImage) {
      return;
    }

    try {
      setState(() {
        _isPickingImage = true;
      });

      final XFile? pickedFile = await _imagePicker
          .pickImage(
        source: ImageSource.gallery,
      )
          .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Image picking timed out');
        },
      );

      if (pickedFile != null && mounted) {
        // Validate image before cropping
        final File imageFile = File(pickedFile.path);
        if (!await _validateImage(imageFile)) {
          return;
        }

        final CroppedFile? croppedFile = await ImageCropper().cropImage(
          sourcePath: pickedFile.path,
          aspectRatio: const CropAspectRatio(ratioX: 1.0, ratioY: 1.0),
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Crop Image',
              toolbarColor: Theme.of(context).primaryColor,
              toolbarWidgetColor: Colors.white,
              initAspectRatio: CropAspectRatioPreset.original,
              lockAspectRatio: true,
            ),
            IOSUiSettings(
              title: 'Crop Image',
            ),
          ],
        );

        if (croppedFile != null && mounted) {
          setState(() {
            _selectedImagePath = croppedFile.path;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPickingImage = false;
        });
      }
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
              style: const TextStyle(
                color: Colors.red,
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
        height: 8.0,
        width: 8.0,
        child: Center(
            child: CircularProgressIndicator(
          strokeWidth: 2.0,
        )),
      );
    } else if (_isUsernameAvailable) {
      return const Icon(Icons.check_circle, color: Colors.green, size: 28);
    } else {
      return const Icon(Icons.cancel, color: Colors.red, size: 28);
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
    if (_selectedImagePath != null || _currentProfilePic != null) {
      setState(() {
        _isUploading = true;
      });

      try {
        final apiService =
            Provider.of<APIIntegrationService>(context, listen: false);

        await apiService.profileService
            .updateProfilePicAndUsername(_selectedImagePath, username, _selectedDate, _selectedGender ?? 'O');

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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating profile details: $error')),
          );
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
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary.withOpacity(0.3),
                            theme.colorScheme.secondary.withOpacity(0.3),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 80,
                        backgroundColor: Colors.grey[200],
                        backgroundImage: _selectedImagePath != null
                            ? FileImage(File(_selectedImagePath!))
                            : (_currentProfilePic != null
                                    ? CachedNetworkImageProvider(_currentProfilePic!)
                                    : const AssetImage(
                                        'assets/images/fox_logo.png'))
                                as ImageProvider,
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: GestureDetector(
                        onTap: (_isUploading || _isPickingImage)
                            ? null
                            : _pickImage,
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: theme.colorScheme.primary,
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  "Choose Your Profile Pic",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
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
                    ((_selectedImagePath != null && _selectedImagePath != '') ||
                        _currentProfilePic != null) &&
                    _isUsernameAvailable &&
                    !_isCheckingUsername)
                  SizedBox(
                    width: double.infinity,
                    height: 64,
                    child: ElevatedButton(
                      onPressed: (_isUploading &&
                              _isUsernameAvailable &&
                              !_isCheckingUsername)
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
                          ? const SizedBox(
                              width: 12,
                              height: 12,
                              child: Center(
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                  strokeWidth: 2,
                                ),
                              ),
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
