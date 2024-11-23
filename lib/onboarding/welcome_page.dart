import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pov/utils/fade_page_route.dart';
import 'package:pov/widgets/buttons/custom_bounceable_button.dart';
import 'experiences_feature_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1F1F1F),
      body: SafeArea(
        bottom: false,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            // Header section with welcome text
            _buildWelcomeText(),
            const SizedBox(height: 20),
            // Logo section
            _buildLogo(),
            const SizedBox(height: 20),
            // Tagline text
            _buildTagline(),
            const SizedBox(height: 24),
            // Call to action button
            _buildGetStartedButton(context),
            const SizedBox(height: 20),
            // Bottom image with animation
            _buildBottomImage(),
          ],
        ),
      ),
    );
  }

  // Welcome text widget with fade-in animation
  Widget _buildWelcomeText() {
    return Text(
      'Welcome!',
      style: GoogleFonts.poppins(
        textStyle: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
    ).animate().fadeIn(delay: 500.ms, duration: 500.ms);
  }

  // Logo widget with fade-in animation
  Widget _buildLogo() {
    return Image.asset(
      'assets/images/logo.png',
      width: 288,
      height: 207,
    ).animate().fadeIn(delay: 700.ms, duration: 500.ms);
  }

  // Tagline text widget with fade-in animation
  Widget _buildTagline() {
    return const Text(
      'Unlock a new Perspective.',
      style: TextStyle(
        color: Colors.white,
        fontSize: 24,
        fontFamily: 'AllRoundGothicBold'
      ),
    ).animate().fadeIn(delay: 900.ms, duration: 500.ms);
  }

  // Get Started button widget with fade-in animation
  Widget _buildGetStartedButton(BuildContext context) {
    return CustomBounceableButton(
      text: 'Get Started!',
      onTap: () {
        Navigator.push(
          context,
          FadePageRoute(const ExperiencesFeaturePage()),
        );
      },
      backgroundColor: const Color(0xFFA4D33B),
      textColor: Colors.white,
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
