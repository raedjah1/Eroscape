import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/LanguageProvider.dart';
import 'package:pov/services/navigation_service.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/utils/fade_page_route.dart';
import 'package:pov/widgets/buttons/custom_bounceable_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingLanguageScreen extends StatefulWidget {
  const OnboardingLanguageScreen({super.key});

  @override
  State<OnboardingLanguageScreen> createState() => _OnboardingLanguageScreenState();
}

class _OnboardingLanguageScreenState extends State<OnboardingLanguageScreen> {
  bool _isLoading = false;
  
  @override
  void initState() {
    super.initState();
    // Delay to ensure providers are initialized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeDefaultLanguage();
    });
  }
  
  // Try to set the default language based on the device locale
  void _initializeDefaultLanguage() {
    try {
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      final locale = View.of(context).platformDispatcher.locale;
      final languageCode = locale.languageCode;
      
      // List of supported language codes
      final supportedLanguages = ['en', 'es', 'fr', 'de', 'ja', 'zh', 'ar'];
      
      // Only set if current code is empty and the device language is supported
      if (languageProvider.currentLanguageCode.isEmpty && 
          supportedLanguages.contains(languageCode)) {
        languageProvider.setLanguage(languageCode);
      }
    } catch (e) {
      // If there's any error, default selection will remain
    }
  }
  
  // Save that the user has selected language to prevent showing this screen again
  Future<void> _saveLanguageSelectionCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('language_selection_completed', true);
  }
  
  // Continue to the next screen (login/signup)
  Future<void> _continueToNextScreen() async {
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
    
    // Ensure a language is selected before proceeding
    if (languageProvider.currentLanguageCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select a language to continue')),
      );
      return;
    }
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      await _saveLanguageSelectionCompleted();
      
      if (mounted) {
        // Navigate to authentication flow
        await NavigationService.navigateAfterAuthentication(context);
      }
    } catch (e) {
      print('Error navigating after language selection: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('An error occurred. Please try again.')),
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
    final languageProvider = Provider.of<LanguageProvider>(context);
    final colorScheme = Theme.of(context).colorScheme;
    final screenHeight = MediaQuery.of(context).size.height;
    
    // Check if a language has been selected
    final hasSelectedLanguage = languageProvider.currentLanguageCode.isNotEmpty;
    
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Stack(
        children: [
          // Background decorative elements
          Positioned(
            top: -screenHeight * 0.1,
            right: -screenHeight * 0.1,
            child: Container(
              width: screenHeight * 0.3,
              height: screenHeight * 0.3,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colorScheme.primary.withOpacity(0.05),
              ),
            ),
          ).animate().fadeIn(duration: 800.ms, delay: 200.ms),
          
          Positioned(
            bottom: -screenHeight * 0.05,
            left: -screenHeight * 0.05,
            child: Container(
              width: screenHeight * 0.2,
              height: screenHeight * 0.2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colorScheme.secondary.withOpacity(0.05),
              ),
            ),
          ).animate().fadeIn(duration: 800.ms, delay: 400.ms),
          
          // Main content
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(24.0, 40.0, 24.0, 0.0),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/black_logo_transparent_background.png',
                        width: 120,
                        height: 90,
                      ).animate().fadeIn(duration: 600.ms),
                      
                      const SizedBox(height: 32),
                      
                      Text(
                        'Choose Your Language',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ).animate().fadeIn(duration: 600.ms, delay: 300.ms),
                      
                      const SizedBox(height: 16),
                      
                      Text(
                        'Select a language to continue',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ).animate().fadeIn(duration: 600.ms, delay: 400.ms),
                    ],
                  ),
                ),
                
                // Language options
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
                    child: AnimateList(
                      delay: 500.ms,
                      interval: 100.ms,
                      effects: [
                        FadeEffect(duration: 500.ms),
                        SlideEffect(begin: const Offset(0, 0.1), end: Offset.zero, duration: 500.ms),
                      ],
                      children: [
                        _buildLanguageCard(context, 'English', 'en', languageProvider),
                        _buildLanguageCard(context, 'Español', 'es', languageProvider),
                        _buildLanguageCard(context, 'Français', 'fr', languageProvider),
                        _buildLanguageCard(context, 'Deutsch', 'de', languageProvider),
                        _buildLanguageCard(context, '日本語', 'ja', languageProvider),
                        _buildLanguageCard(context, '中文', 'zh', languageProvider),
                        _buildLanguageCard(context, 'العربية', 'ar', languageProvider),
                      ],
                    ),
                  ),
                ),
                
                // Continue button
                Padding(
                  padding: const EdgeInsets.fromLTRB(24.0, 0.0, 24.0, 32.0),
                  child: CustomBounceableButton(
                    text: 'Continue',
                    onTap: (_isLoading || !hasSelectedLanguage) ? null : _continueToNextScreen,
                    backgroundColor: hasSelectedLanguage ? colorScheme.primary : colorScheme.primary.withOpacity(0.5),
                    textColor: colorScheme.onPrimary,
                    fontSize: 18,
                    fontFamily: 'GilroyBold',
                    padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 18.0),
                    isLoading: _isLoading,
                  ).animate().fadeIn(duration: 600.ms, delay: 700.ms),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageCard(
    BuildContext context,
    String languageName,
    String languageCode,
    LanguageProvider languageProvider,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = languageProvider.currentLanguageCode == languageCode;

    return GestureDetector(
      onTap: () async {
        if (_isLoading) return; // Prevent taps during loading
        await languageProvider.setLanguage(languageCode);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected 
              ? colorScheme.primary.withOpacity(0.1) 
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected 
                ? colorScheme.primary 
                : colorScheme.onSurface.withOpacity(0.1),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Globe icon
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected 
                    ? colorScheme.primary.withOpacity(0.2) 
                    : colorScheme.onSurface.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.language,
                color: isSelected 
                    ? colorScheme.primary 
                    : colorScheme.onSurface.withOpacity(0.7),
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            
            // Language name
            Expanded(
              child: Text(
                languageName,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            
            // Check mark for selected language
            if (isSelected)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check,
                  color: colorScheme.onPrimary,
                  size: 16,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AnimateList extends StatelessWidget {
  final List<Widget> children;
  final Duration delay;
  final Duration interval;
  final List<Effect> effects;

  const AnimateList({
    super.key,
    required this.children,
    required this.delay,
    required this.interval,
    required this.effects,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: children.length,
      padding: EdgeInsets.zero,
      physics: const BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        return children[index]
            .animate()
            .custom(
              delay: delay + (interval * index),
              begin: 0.0,
              end: 1.0,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: child,
                  ),
                );
              },
            );
      },
    );
  }
} 