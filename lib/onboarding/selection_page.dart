import 'package:flutter/material.dart';
import 'package:pov/screens/authentication_screens/login_screen.dart';
import 'package:flutter_bounceable/flutter_bounceable.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/profile_screens/upload_profile_picture_screen.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SelectionPage extends StatelessWidget {
  const SelectionPage({super.key});

  Future<void> _saveUserMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_mode', mode);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildHeader(context),
            _buildSelectionButtons(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Select one to continue',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .headlineMedium!
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 10),
          Text(
            'Don\'t worry, you can change this later',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionButtons(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          _buildSelectionButton(
            context: context,
            title: 'Create',
            imagePath: 'assets/images/create.jpeg',
            margin: const EdgeInsets.all(20),
            onTap: () => _handleSelection(context, 'creator'),
          ),
          _buildSelectionButton(
            context: context,
            title: 'Spectate',
            imagePath: 'assets/images/spectate.jpeg',
            margin: const EdgeInsets.all(16),
            onTap: () => _handleSelection(context, 'spectator'),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionButton({
    required BuildContext context,
    required String title,
    required String imagePath,
    required EdgeInsets margin,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: Bounceable(
        scaleFactor: 0.7,
        onTap: onTap,
        child: Container(
          width: double.infinity,
          margin: margin,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: colorScheme.surface,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  imagePath,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              Positioned(
                bottom: 20,
                right: 20,
                child: Row(
                  children: [
                    Text(
                      title,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall!
                          .copyWith(
                              color: colorScheme.onPrimary,
                              fontFamily: AppFonts.gilroyExtrabold,
                              fontSize: 24),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      Icons.arrow_forward,
                      color: colorScheme.onPrimary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleSelection(BuildContext context, String mode) async {
    await _saveUserMode(mode);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final username = prefs.getString('username');

    if (token != null) {
      if (mode == 'creator') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const CreatorMainScreen()),
        );
      } else {
        if (username != null && !username.contains('@')) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => HomeScreen()),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => UploadProfilePictureScreen()),
          );
        }
      }
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }
}
