import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pov/utils/fade_page_route.dart';
import 'package:pov/widgets/buttons/custom_bounceable_button.dart';
import 'package:pov/screens/authentication_screens/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/services/navigation_service.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            // Header section with welcome text
            _buildWelcomeText(colorScheme),
            const SizedBox(height: 20),
            // Logo section
            _buildLogo(Theme.of(context).brightness),
            const SizedBox(height: 20),
            // Tagline text
            _buildTagline(colorScheme),
            const SizedBox(height: 24),
            // Call to action button
            _buildGetStartedButton(context, colorScheme),
            const SizedBox(height: 20),
            // Bottom image with animation
            _buildBottomImage(),
          ],
        ),
      ),
    );
  }

  // Welcome text widget with fade-in animation
  Widget _buildWelcomeText(ColorScheme colorScheme) {
    return Text(
      'Welcome!',
      style: GoogleFonts.poppins(
        textStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
    ).animate().fadeIn(delay: 500.ms, duration: 500.ms);
  }

  // Logo widget with fade-in animation
  Widget _buildLogo(Brightness brightness) {
    return Image.asset(
      brightness == Brightness.light
          ? 'assets/images/black_logo_transparent_background.png'
          : 'assets/images/logo.png',
      width: 288,
      height: 207,
    ).animate().fadeIn(delay: 700.ms, duration: 500.ms);
  }

  // Tagline text widget with fade-in animation
  Widget _buildTagline(ColorScheme colorScheme) {
    return Text(
      'Unlock a new Perspective.',
      style: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 24,
          fontFamily: 'AllRoundGothicBold'),
    ).animate().fadeIn(delay: 900.ms, duration: 500.ms);
  }

  // Get Started button widget with fade-in animation
  Widget _buildGetStartedButton(BuildContext context, ColorScheme colorScheme) {
    return CustomBounceableButton(
      text: 'Get Started!',
      onTap: () async {
        try {
          // Set a default user mode since we're skipping selection page
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_mode', 'spectator');
          
          // Use the navigation service to determine the right screen to show
          await NavigationService.navigateAfterAuthentication(context);
        } catch (e) {
          print('Error in welcome page navigation: $e');
          // Fallback to login screen on any error
          Navigator.pushReplacement(
            context,
            FadePageRoute(const LoginScreen()),
          );
        }
      },
      backgroundColor: colorScheme.primary,
      textColor: colorScheme.onPrimary,
      fontSize: 20,
      fontFamily: 'GilroyBold',
    ).animate().fadeIn(delay: 1100.ms, duration: 500.ms);
  }

  // Bottom image widget with slide-up animation
  Widget _buildBottomImage() {
    return Expanded(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.all(0),
          child: Image.asset(
            'assets/images/welcome_phone.png',
            fit: BoxFit.cover,
          ).animate().slideY(
                begin: 1,
                end: 0,
                delay: 300.ms,
                duration: 800.ms,
                curve: Curves.easeOutQuad,
              ),
        ),
      ),
    );
  }
}
