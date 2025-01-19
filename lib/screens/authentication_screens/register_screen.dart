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
            MaterialPageRoute(builder: (context) => UploadProfilePictureScreen()),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color onSurface = Theme.of(context).colorScheme.onSurface;
    final Color surface = Theme.of(context).colorScheme.surface;

    return Scaffold(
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
                  // Header section
                  _buildHeader(onSurface),

                  // Form fields
                  _buildFormFields(surface, Colors.white),

                  const SizedBox(height: 28),

                  // Register button
                  _buildRegisterButton(),

                  const SizedBox(height: 20),

                  // Social login section
                  _buildSocialLoginSection(onSurface),

                  // Login link section
                  _buildLoginSection(onSurface),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Builds the header section with welcome text
  Widget _buildHeader(Color onSurface) {
    return Column(
      children: [
        const SizedBox(height: 24),
        Text(
          'Welcome!',
          style: TextStyle(
            fontFamily: 'GilroyBold',
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Create your Account',
          style: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  // Builds all form input fields
  Widget _buildFormFields(Color surface, Color textColor) {
    return Column(
      children: [
        _buildTextField('First Name', _firstNameController, surface, textColor,
            validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter First Name';
          }
          if (value.length < 2) {
            return 'First Name must be at least 2 characters';
          }
          if (value.length > 30) {
            return 'First Name must be less than 30 characters';
          }
          if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
            return 'First Name can only contain letters';
          }
          return null;
        }),
        const SizedBox(height: 20),
        _buildTextField('Last Name', _lastNameController, surface, textColor,
            validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter Last Name';
          }
          if (value.length < 2) {
            return 'Last Name must be at least 2 characters';
          }
          if (value.length > 30) {
            return 'Last Name must be less than 30 characters';
          }
          if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
            return 'Last Name can only contain letters';
          }
          return null;
        }),
        const SizedBox(height: 20),
        _buildTextField('Email Address', _emailController, surface, textColor,
            isEmail: true),
        const SizedBox(height: 20),
        _buildTextField('Password', _passwordController, surface, textColor,
            isPassword: true),
        const SizedBox(height: 20),
        _buildTextField(
            'Confirm Password', _confirmPasswordController, surface, textColor,
            isPassword: true),
        const SizedBox(height: 20),
        _buildPrivacyAndTermsLinks(),
        const SizedBox(height: 10),
      ],
    );
  }

  // Builds the register button with loading state
  Widget _buildRegisterButton() {
    return SizedBox(
      width: double.infinity,
      height: 62,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _register,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColorLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shadowColor: Colors.black.withOpacity(0.25),
          elevation: 4,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 2,
                  ),
                ),
              )
            : const Text(
                'Create your Account',
                style: TextStyle(
                  fontFamily: 'GilroyBold',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
      ),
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
          fontSize: 16,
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

    await _handleAuthSuccess(response);
  }

  Future<void> _handleAuthSuccess(dynamic response) async {
    _showLoadingDialog();
    final String token = response['token'];
    final String? username = response['username'];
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

    if (profileProvider.interests.isEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (context) => HashtagScreen(apiService: apiService)),
      );
    } else if (username == null || username.contains('@')) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => UploadProfilePictureScreen()),
      );
    } else {
      final prefs = await SharedPreferences.getInstance();
      final userMode = prefs.getString('user_mode');

      if (userMode == 'creator') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const CreatorMainScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen()),
        );
      }
    }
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

  void _loginFacebook(Map<String, dynamic> userData) async {
    _showLoadingDialog();
    final response = await _authService.signInFacebook(userData);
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

  // Builds the Google sign in button
  Widget _buildGoogleButton() {
    return ElevatedButton.icon(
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        minimumSize: const Size(160, 116),
      ),
      icon: Padding(
        padding: const EdgeInsets.only(right: 24),
        child: Image.asset(
          'assets/images/google_icon.png',
          height: 48,
        ),
      ),
      label: const Text(
        'Google',
        style: TextStyle(
          fontFamily: AppFonts.gilroySemiBold,
          fontSize: 28,
          color: Colors.black,
        ),
      ),
    );
  }

  // Builds the social login section with Google, Facebook and Apple buttons
  Widget _buildSocialLoginSection(Color onSurface) {
    return Column(
      children: [
        Text(
          'or continue with',
          style: TextStyle(
            fontFamily: AppFonts.gilroyMedium,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 20),
        _buildSocialLoginButtons(),
      ],
    );
  }

  // Builds the social login buttons
  Widget _buildSocialLoginButtons() {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildGoogleButton(),
              const SizedBox(width: 24),
              _buildFacebookButton(),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildAppleButton(),
        const SizedBox(height: 24),
      ],
    );
  }

  // Builds the Facebook sign in button
  Widget _buildFacebookButton() {
    return ElevatedButton.icon(
      onPressed: () async {
        final LoginResult result = await FacebookAuth.instance.login(
            permissions: ['email', 'public_profile'],
            loginTracking: LoginTracking.enabled);
        if (result.status == LoginStatus.success) {
          final userData = await FacebookAuth.instance.getUserData();
          _loginFacebook(userData);
        } else {
          print('Facebook login failed: ${result.message}');

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('Facebook sign in failed. Please try again later.')),
          );
        }
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        minimumSize: const Size(160, 116),
      ),
      icon: const Padding(
        padding: EdgeInsets.only(right: 24),
        child: Icon(
          Icons.facebook,
          color: Colors.white,
          size: 56,
        ),
      ),
      label: const Text(
        'Facebook',
        style: TextStyle(
          fontFamily: AppFonts.gilroySemiBold,
          fontSize: 28,
          color: Colors.white,
        ),
      ),
    );
  }

  // Builds the Apple sign in button
  Widget _buildAppleButton() {
    return ElevatedButton.icon(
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        minimumSize: const Size(double.infinity, 64),
      ),
      icon: const Padding(
        padding: EdgeInsets.only(right: 8),
        child: Icon(
          Icons.apple,
          color: Colors.white,
          size: 32,
        ),
      ),
      label: const Text(
        'Continue with Apple',
        style: TextStyle(
          fontFamily: AppFonts.gilroySemiBold,
          fontSize: 16,
          color: Colors.white,
        ),
      ),
    );
  }

  // Builds the login section with link
  Widget _buildLoginSection(Color onSurface) {
    return Column(
      children: [
        Text(
          'Already have an account?',
          style: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LoginScreen()),
            );
          },
          child: const Text(
            'Log In',
            style: TextStyle(
              fontFamily: 'GilroyMedium',
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: primaryColorLight,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(String label, TextEditingController controller,
      Color surface, Color onSurface,
      {bool isPassword = false,
      bool isEmail = false,
      String? Function(String?)? validator}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        validator: validator ??
            (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter $label';
              }
              if (isEmail && !EmailValidator.validate(value)) {
                return 'Please enter a valid email address';
              }
              return null;
            },
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          border: InputBorder.none,
          hintText: label,
          hintStyle: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: onSurface.withOpacity(0.45),
          ),
        ),
        style: const TextStyle(color: Colors.white),
      ),
    );
  }
}
