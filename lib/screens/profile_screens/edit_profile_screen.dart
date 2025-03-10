import 'package:flutter/material.dart';
import 'package:pov/widgets/form/GeneralTextFormField.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/form/UploadImageItem.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  _EditProfileScreenState createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  File? _profilePicture;
  File? _profileBanner;
  bool _isUsernameAvailable = true;
  bool _isCheckingUsername = false;
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _apnsToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _initializeData();
      await _getAPNSToken();
      setState(() {
        _isInitializing = false;
      });
    });
  }

  Future<void> _getAPNSToken() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final token = await messaging.getAPNSToken();
      setState(() {
        _apnsToken = token;
      });
      print('APNS Token: $_apnsToken');
    } catch (e) {
      print('Error getting APNS token: $e');
    }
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

    print('Profile Picture URL: ${profileProvider.profilePicUrl}');
    print('Cover Picture URL: ${profileProvider.coverPicUrl}');
    print('Username: ${profileProvider.username}');
    print('Bio: ${profileProvider.bio}');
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
        Text(
          'Username',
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

  @override
  Widget build(BuildContext context) {
    final profileProvider = Provider.of<ProfileProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Edit Profile',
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
                  Text(
                    'Loading profile data...',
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
              UploadImageItem(
                label: 'Profile Picture',
                defaultThumbnailUrl: profileProvider.profilePicUrl,
                onImageSelected: (File? image, String? _) {
                  print('Profile Picture Selected: ${image?.path}');
                  setState(() {
                    _profilePicture = image;
                  });
                },
                isBanner: false,
              ),
              const SizedBox(height: 24),
              UploadImageItem(
                label: 'Profile Banner',
                defaultThumbnailUrl: profileProvider.coverPicUrl,
                onImageSelected: (File? image, String? _) {
                  print('Profile Banner Selected: ${image?.path}');
                  setState(() {
                    _profileBanner = image;
                  });
                },
                isBanner: true,
              ),
              const SizedBox(height: 24),
              _buildUsernameField(),
              const SizedBox(height: 24),
              Text(
                'Bio',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFamily: 'GilroyMedium',
                ),
              ),
              const SizedBox(height: 8),
              GeneralTextFormField(
                TextController: _bioController,
                hintText: 'Change your bio',
                radius: 8,
                maxLines: 3,
                maxLength: 250,
              ),
              const SizedBox(height: 32),
              Container(
                width: screenWidth,
                height: 56,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : () async {
                          if (_isUsernameAvailable &&
                              _usernameController.text.isNotEmpty) {
                            setState(() {
                              _isLoading = true;
                            });
                            try {
                              final success =
                                  await profileProvider.updateUserDetails(
                                _usernameController.text,
                                _bioController.text,
                                _profilePicture,
                                _profileBanner,
                              );
                              if (mounted) {
                                if (success) {
                                  await profileProvider.refreshAllData();
                                  
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Profile updated successfully'),
                                        backgroundColor: Colors.green,
                                    ),
                                  );
                                  Navigator.pop(context);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('Failed to update profile'),
                                        backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            } catch (e) {
                              if (mounted) {
                                // Check if the error is related to file size
                                final String errorMsg = e.toString();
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
                                    SnackBar(
                                        content:
                                            Text('Error updating profile: $e'),
                                        backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            } finally {
                              if (mounted) {
                                setState(() {
                                  _isLoading = false;
                                });
                              }
                            }
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Please enter a valid username')),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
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
                          'Save Changes',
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
              Container(
                width: screenWidth,
                height: 56,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                child: ElevatedButton(
                  onPressed: () {
                    // Handle delete account logic
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Delete Account',
                    style: TextStyle(
                      fontFamily: 'GilroyBold',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
