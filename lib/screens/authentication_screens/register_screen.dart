import 'dart:io';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/authentication_screens/HashTagScreen.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/profile_screens/privacy_policy_screen.dart';
import 'package:pov/screens/profile_screens/terms_of_use_screen.dart';
import 'package:pov/screens/profile_screens/upload_profile_picture_screen.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/themes/constants.dart';
import 'package:pov/services/api/auth_service.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'login_screen.dart';
import 'package:email_validator/email_validator.dart';
import 'package:html_unescape/html_unescape.dart';
import 'package:pov/screens/profile_screens/email_verification.dart';
import 'package:pov/screens/profile_screens/first_time_profile_screen.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/widgets/common/localized_error_text.dart';
import 'package:pov/utils/app_localizations.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  _RegisterScreenState createState() {
    return _RegisterScreenState();
  }
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final AuthService _authService = AuthService(APIIntegrationService());
  final HtmlUnescape _htmlUnescape = HtmlUnescape();
  bool _isLoading = false;
  bool _obscureText = true;
  bool _obscureConfirmText = true;

  final _formKey = GlobalKey<FormState>();

  String _sanitizeInput(String input) {
    // Remove HTML tags
    String sanitized = input.replaceAll(RegExp(r'<[^>]*>'), '');

    // Decode HTML entities
    sanitized = _htmlUnescape.convert(sanitized);

    // Remove special characters except basic punctuation
    sanitized = sanitized.replaceAll(RegExp(r'[^\w\s.,!?@-]'), '');

    // Trim whitespace
    sanitized = sanitized.trim();

    return sanitized;
  }

  void _register() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      // First, initiate email verification
      final verificationResponse = await _authService.initiateEmailVerification(
        _sanitizeInput(_emailController.text),
      );

      setState(() {
        _isLoading = false;
      });

      if (!verificationResponse['success']) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(verificationResponse['message'] ?? 'Failed to send verification code')),
        );
        return;
      }

      // Navigate to email verification screen
      if (!mounted) return;
      final verificationResult = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (context) => EmailVerificationScreen(
            email: _sanitizeInput(_emailController.text),
            requestId: int.parse(verificationResponse['request_id'].toString()),
          ),
        ),
      );

      // If verification was successful, proceed with registration
      if (verificationResult != null && verificationResult['success'] == true) {
        setState(() {
          _isLoading = true;
        });

        // Show loading dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              content: Row(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(width: 20),
                  const Text("Creating your account..."),
                ],
              ),
            );
          },
        );

        final response = await _authService.register(
          _sanitizeInput(_firstNameController.text),
          _sanitizeInput(_lastNameController.text),
          _sanitizeInput(_emailController.text),
          _passwordController.text,
          _confirmPasswordController.text,
        );

        // Dismiss loading dialog
        if (!mounted) return;
        Navigator.of(context).pop();

        setState(() {
          _isLoading = false;
        });

        if (!mounted) return;

        if (response.containsKey('error')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response['message'])),
          );
        } else {
          final String token = response['token'];
          final apiService = Provider.of<APIIntegrationService>(context, listen: false);

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('auth_token', token);

          apiService.token = token;

          // Navigate to profile setup
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => FirstTimeProfileScreen(
                isCreatorMode: false, // Default to spectator mode for new users
              ),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color surface = Theme.of(context).colorScheme.surface;
    return Stack(
      children: [
        Scaffold(
          backgroundColor: surface,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Header section with welcome text
                      _buildHeader(onSurface),
                      
                      // Form fields
                      _buildFormFields(onSurface, surface),
                      
                      // Sign up button
                      _buildSignUpButton(),
                      
                      // Social login section
                      _buildSocialLoginSection(onSurface),
                      
                      // Log in link
                      _buildLoginSection(onSurface),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_isLoading)
          Container(
            color: Colors.black54,
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
      ],
    );
  }

  // Builds the header section with welcome text
  Widget _buildHeader(Color onSurface) {
    return Column(
      children: [
        const SizedBox(height: 12),
        LocalizedText(
          AppStrings.createAccount,
          style: TextStyle(
            fontFamily: 'GilroyBold',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 6),
        LocalizedText(
          AppStrings.signupDescription,
          style: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  // Builds all form input fields
  Widget _buildFormFields(Color surface, Color textColor) {
    return Column(
      children: [
        _buildNameFields(surface),
        const SizedBox(height: 12),
        _buildEmailField(surface),
        const SizedBox(height: 12),
        _buildPasswordField(surface),
        const SizedBox(height: 12),
        _buildConfirmPasswordField(surface),
        const SizedBox(height: 12),
        _buildPrivacyAndTermsLinks(),
      ],
    );
  }

  // Builds the sign-up button
  Widget _buildSignUpButton() {
    return Column(
      children: [
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 62,
          child: ElevatedButton(
            onPressed: _register,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColorLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shadowColor: Colors.black.withOpacity(0.25),
              elevation: 4,
            ),
            child: LocalizedText(
              AppStrings.signup,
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
      ],
    );
  }

  // Builds privacy policy and terms of use links
  Widget _buildPrivacyAndTermsLinks() {
    final colorScheme = Theme.of(context).colorScheme;
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'GilroyRegular',
          fontSize: 12,
          fontStyle: FontStyle.italic,
          color: colorScheme.onSurface.withOpacity(0.6),
        ),
        children: [
          const TextSpan(text: 'By joining, you agree to our '),
          TextSpan(
            text: 'Privacy Policy',
            style: TextStyle(
              color: colorScheme.primary.withOpacity(0.75),
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const PrivacyPolicyScreen()),
                );
              },
          ),
          const TextSpan(text: ' and '),
          TextSpan(
            text: 'Terms of Use',
            style: TextStyle(
              color: colorScheme.primary.withOpacity(0.75),
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const TermsOfUseScreen()),
                );
              },
          ),
        ],
      ),
    );
  }

  Future<void> _handleSocialLogin(dynamic response) async {
    if (!mounted) return;

    if (response.containsKey('error')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'])),
      );
      return;
    }

    // For social sign-ups from the register screen, always mark as first login
    if (!response.containsKey('is_first_login')) {
      response['is_first_login'] = true;
    }
    
    await _handleAuthSuccess(response);
  }

  Future<void> _handleAuthSuccess(dynamic response) async {
    _showLoadingDialog();
    final String token = response['token'];
    final String? username = response['username'];
    final bool isFirstLogin = response['is_first_login'] ?? true; // Default to true for register
    final apiService =
        Provider.of<APIIntegrationService>(context, listen: false);
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('auth_token', token);
    if (username != null) {
      await prefs.setString('username', username);
    }
    apiService.token = token;

    final profileProvider =
        Provider.of<ProfileProvider>(context, listen: false);
    await profileProvider.loadInterests();

    if (!mounted) return;
    _hideLoadingDialog();

    // For new registrations, always go to profile setup first
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => FirstTimeProfileScreen(
          isCreatorMode: false, // Default to spectator mode for new users
        ),
      ),
    );
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      },
    );
  }

  void _hideLoadingDialog() {
    Navigator.of(context).pop();
  }

  void _loginGoogle(String token) async {
    _showLoadingDialog();
    final response = await _authService.signInGoogle(token);
    if (!mounted) return;
    _hideLoadingDialog();
    await _handleSocialLogin(response);
  }

  void _loginApple(String token) async {
    _showLoadingDialog();
    final response = await _authService.signInApple(token);
    if (!mounted) return;
    _hideLoadingDialog();
    await _handleSocialLogin(response);
  }

  // Builds the social login section with Google and Apple buttons
  Widget _buildSocialLoginSection(Color onSurface) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Divider(
                color: onSurface.withOpacity(0.2),
                thickness: 1,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: LocalizedText(
                AppStrings.orSeparator,
                style: TextStyle(
                  fontFamily: 'GilroyMedium',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: onSurface.withOpacity(0.5),
                ),
              ),
            ),
            Expanded(
              child: Divider(
                color: onSurface.withOpacity(0.2),
                thickness: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildSocialLoginButtons(),
      ],
    );
  }

  // Builds the social login buttons
  Widget _buildSocialLoginButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Expanded(
          child: _buildGoogleButton(),
        ),
        const SizedBox(width: 12),
        if (Platform.isIOS)
          Expanded(
            child: _buildAppleButton(),
          ),
      ],
    );
  }

  // Builds the Google sign in button
  Widget _buildGoogleButton() {
    return SizedBox(
      height: 62,
      child: ElevatedButton.icon(
        onPressed: () async {
          final GoogleSignIn googleSignIn = GoogleSignIn();
          try {
            final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
            if (googleUser != null) {
              final GoogleSignInAuthentication googleAuth =
                  await googleUser.authentication;
              final String? token = googleAuth.idToken;

              if (token != null) {
                _loginGoogle(token);
              } else {
                print('Failed to get Google sign-in token');

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content:
                          Text('Google sign in failed. Please try again later.')),
                );
              }
            }
          } catch (error) {
            print('Error during Google sign-in: $error');

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content:
                      Text('Google sign in failed. Please try again later.')),
            );
          }
        },
        style: ElevatedButton.styleFrom(
          foregroundColor: Colors.black,
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        icon: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Image.asset(
            'assets/images/google_icon.png',
            height: 24,
          ),
        ),
        label: const Text(
          'Google',
          style: TextStyle(
            fontFamily: AppFonts.gilroySemiBold,
            fontSize: 16,
            color: Colors.black,
          ),
        ),
      ),
    );
  }

  // Builds the Apple sign in button
  Widget _buildAppleButton() {
    return SizedBox(
      height: 62,
      child: ElevatedButton.icon(
        onPressed: () async {
          try {
            final credential = await SignInWithApple.getAppleIDCredential(
              scopes: [
                AppleIDAuthorizationScopes.email,
                AppleIDAuthorizationScopes.fullName,
              ],
            );

            _loginApple(credential.authorizationCode);
          } catch (error) {
            print('Apple sign in failed: $error');

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Apple sign in failed. Please try again later.')),
            );
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        icon: const Padding(
          padding: EdgeInsets.only(right: 12),
          child: Icon(
            Icons.apple,
            color: Colors.white,
            size: 24,
          ),
        ),
        label: const Text(
          'Apple',
          style: TextStyle(
            fontFamily: AppFonts.gilroySemiBold,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  // Builds the login section with link
  Widget _buildLoginSection(Color onSurface) {
    return Column(
      children: [
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            LocalizedText(
              AppStrings.alreadyHaveAccount,
              style: TextStyle(
                fontFamily: 'GilroyMedium',
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: onSurface,
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              },
              child: LocalizedText(
                AppStrings.login,
                style: TextStyle(
                  fontFamily: 'GilroyMedium',
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: primaryColorLight,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildNameFields(Color onSurface) {
    return Row(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF343434),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextField(
              controller: _firstNameController,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 16),
                border: InputBorder.none,
                hintText: AppLocalizations.of(context)?.translate(AppStrings.enterFirstName) ?? 'First Name',
                hintStyle: TextStyle(
                  fontFamily: 'GilroyMedium',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withOpacity(0.45),
                ),
              ),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF343434),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextField(
              controller: _lastNameController,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 16),
                border: InputBorder.none,
                hintText: AppLocalizations.of(context)?.translate(AppStrings.enterLastName) ?? 'Last Name',
                hintStyle: TextStyle(
                  fontFamily: 'GilroyMedium',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withOpacity(0.45),
                ),
              ),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmailField(Color onSurface) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextField(
        controller: _emailController,
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: InputBorder.none,
          hintText: AppLocalizations.of(context)?.translate(AppStrings.enterEmail) ?? 'Enter your Email here',
          hintStyle: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.45),
          ),
        ),
        style: const TextStyle(color: Colors.white),
      ),
    );
  }

  Widget _buildPasswordField(Color onSurface) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextField(
        controller: _passwordController,
        obscureText: _obscureText,
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: InputBorder.none,
          hintText: AppLocalizations.of(context)?.translate(AppStrings.enterPassword) ?? 'Enter your Password here',
          hintStyle: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.45),
          ),
          suffixIcon: IconButton(
            icon: Icon(
              _obscureText ? Icons.visibility : Icons.visibility_off,
              color: Colors.white.withOpacity(0.45),
            ),
            onPressed: () {
              setState(() {
                _obscureText = !_obscureText;
              });
            },
          ),
        ),
        style: const TextStyle(color: Colors.white),
      ),
    );
  }

  Widget _buildConfirmPasswordField(Color onSurface) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextField(
        controller: _confirmPasswordController,
        obscureText: _obscureConfirmText,
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: InputBorder.none,
          hintText: AppLocalizations.of(context)?.translate(AppStrings.confirmYourPassword) ?? 'Confirm your Password',
          hintStyle: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.45),
          ),
          suffixIcon: IconButton(
            icon: Icon(
              _obscureConfirmText ? Icons.visibility : Icons.visibility_off,
              color: Colors.white.withOpacity(0.45),
            ),
            onPressed: () {
              setState(() {
                _obscureConfirmText = !_obscureConfirmText;
              });
            },
          ),
        ),
        style: const TextStyle(color: Colors.white),
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: LocalizedText(
          AppStrings.error,
          style: TextStyle(
            fontFamily: AppFonts.gilroyBold,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(
            fontFamily: AppFonts.gilroyMedium,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: LocalizedText(
              AppStrings.ok,
              style: TextStyle(
                color: primaryColorLight,
                fontFamily: AppFonts.gilroyBold,
              ),
            ),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
