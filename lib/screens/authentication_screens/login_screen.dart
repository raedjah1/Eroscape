import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/screens/authentication_screens/register_screen.dart';
import 'package:pov/screens/authentication_screens/HashTagScreen.dart';
import 'package:pov/screens/creator/main_screen.dart';
import 'package:pov/screens/profile_screens/upload_profile_picture_screen.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/themes/constants.dart';
import 'package:pov/services/api/auth_service.dart';
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:pov/screens/authentication_screens/forgotpassword_screen.dart';
import 'package:pov/widgets/network/NetworkErrorWidget.dart';
import 'package:pov/screens/profile_screens/first_time_profile_screen.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/utils/app_localizations.dart';
import 'package:pov/widgets/common/localized_text.dart';
import 'package:pov/widgets/common/localized_error_text.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthService _authService = AuthService(APIIntegrationService());
  bool _obscureText = true;
  bool _isLoading = false;

  void _showLoadingDialog() {
    setState(() {
      _isLoading = true;
    });
  }

  void _hideLoadingDialog() {
    setState(() {
      _isLoading = false;
    });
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

  void _login() async {
    _showLoadingDialog();
    final response = await _authService.signIn(
      _emailController.text,
      _passwordController.text,
    );

    if (!mounted) return;
    _hideLoadingDialog();

    if (response.containsKey('error')) {
      _showErrorDialog(response['message']);
      return;
    }

    await _handleAuthSuccess(response);
  }

  Future<void> _handleSocialLogin(dynamic response) async {
    if (!mounted) return;

    if (response.containsKey('error')) {
      _showErrorDialog(response['message']);
      return;
    }

    print("Social login successful, checking if first login...");
    print("is_first_login flag: ${response['is_first_login']}");
    
    await _handleAuthSuccess(response);
  }

  Future<void> _handleAuthSuccess(dynamic response) async {
    if (!mounted) return;

    _showLoadingDialog();

    try {
      final result = await InternetAddress.lookup('google.com');
      if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
        final String token = response['token'];
        final String? username = response['username'];
        final bool isFirstLogin = response['is_first_login'] ?? false;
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

        try {
          await profileProvider.loadInterests();

          if (!mounted) return;
          _hideLoadingDialog();

          if (isFirstLogin) {
            print("First login detected, navigating to profile setup");
            final userMode = prefs.getString('user_mode');
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => FirstTimeProfileScreen(
                  isCreatorMode: userMode == 'creator',
                ),
              ),
            );
          } else if (profileProvider.interests.isEmpty) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => HashtagScreen(apiService: apiService),
              ),
            );
          } else if (username == null || username.contains('@')) {
            final userMode = prefs.getString('user_mode');
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => FirstTimeProfileScreen(
                  isCreatorMode: userMode == 'creator',
                ),
              ),
            );
          } else {
            final prefs = await SharedPreferences.getInstance();
            final userMode = prefs.getString('user_mode');

            if (userMode == 'creator') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const CreatorMainScreen(),
                ),
              );
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => HomeScreen()),
              );
            }
          }
        } catch (e) {
          if (!mounted) return;
          _hideLoadingDialog();
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => NetworkErrorWidget(
              onRetry: () {
                Navigator.pop(context);
                _handleAuthSuccess(response);
              },
              message: 'Unable to load your interests. Please try again.',
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      _hideLoadingDialog();
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => NetworkErrorWidget(
          onRetry: () {
            Navigator.pop(context);
            _handleAuthSuccess(response);
          },
          message:
              'Unable to connect to our servers. Please check your connection.',
        ),
      );
    }
  }

  void _loginGoogle(String token) async {
    _showLoadingDialog();
    print("Starting Google sign-in process...");
    final response = await _authService.signInGoogle(token);
    print("Google sign-in response: ${response.toString()}");
    if (!mounted) return;
    _hideLoadingDialog();
    await _handleSocialLogin(response);
  }

  void _loginApple(String token) async {
    _showLoadingDialog();
    print("Starting Apple sign-in process...");
    final response = await _authService.signInApple(token);
    print("Apple sign-in response: ${response.toString()}");
    if (!mounted) return;
    _hideLoadingDialog();
    await _handleSocialLogin(response);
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Header section with welcome text
                    _buildHeader(onSurface),

                    // Email input field
                    _buildEmailField(onSurface),

                    // Password input field
                    _buildPasswordField(onSurface),

                    // Forgot password link
                    _buildForgotPasswordLink(),

                    // Login button
                    _buildLoginButton(),

                    // Social login section
                    _buildSocialLoginSection(onSurface),

                    // Sign up section
                    _buildSignUpSection(onSurface),

                    const SizedBox(height: 20),
                  ],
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
        const SizedBox(height: 24),
        LocalizedText(
          AppStrings.welcome,
          style: TextStyle(
            fontFamily: 'GilroyBold',
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 10),
        LocalizedText(
          AppStrings.loginDescription,
          style: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  // Builds the email input field
  Widget _buildEmailField(Color onSurface) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(
          AppStrings.email,
          style: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF343434),
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            controller: _emailController,
            decoration: InputDecoration(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              border: InputBorder.none,
              hintText: AppLocalizations.of(context)?.translate(AppStrings.enterEmail) ?? 'Enter your Email here',
              hintStyle: TextStyle(
                fontFamily: 'GilroyMedium',
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white.withOpacity(0.45),
              ),
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // Builds the password input field
  Widget _buildPasswordField(Color onSurface) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(
          AppStrings.password,
          style: TextStyle(
            fontFamily: 'GilroyMedium',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: onSurface,
          ),
        ),
        const SizedBox(height: 10),
        Container(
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
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              border: InputBorder.none,
              hintText: AppLocalizations.of(context)?.translate(AppStrings.enterPassword) ?? 'Enter your Password here',
              hintStyle: TextStyle(
                fontFamily: 'GilroyMedium',
                fontSize: 16,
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
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // Builds the forgot password link
  Widget _buildForgotPasswordLink() {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const ForgotPasswordScreen()),
            );
          },
          child: Center(
            child: LocalizedText(
              AppStrings.forgotPassword,
              style: TextStyle(
                fontFamily: 'GilroyMedium',
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: primaryColorLight,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // Builds the login button
  Widget _buildLoginButton() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 62,
          child: ElevatedButton(
            onPressed: _login,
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
              AppStrings.login,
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
      ],
    );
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
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Expanded(
              child: _buildGoogleButton(),
            ),
            const SizedBox(width: 16),
            if (Platform.isIOS) 
              Expanded(
                child: _buildAppleButton(),
              ),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // Builds the Google sign in button
  Widget _buildGoogleButton() {
    return SizedBox(
      height: 62,
      child: ElevatedButton.icon(
        onPressed: () async {
          try {
            final GoogleSignIn googleSignIn = GoogleSignIn();
            final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

            if (googleUser != null) {
              final GoogleSignInAuthentication googleAuth =
                  await googleUser.authentication;

              _loginGoogle(googleAuth.idToken ?? '');
            }
          } catch (error) {
            print('Error signing in with Google: $error');
            if (!mounted) return;
            
            _showErrorDialog('Failed to sign in with Google. Please try again.');
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        icon: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Image.asset(
            'assets/images/google_icon.png',
            height: 24,
          ),
        ),
        label: Text(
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

            _loginApple(credential.identityToken ?? '');
          } catch (error) {
            print('Error signing in with Apple: $error');
            if (!mounted) return;
            
            _showErrorDialog('Failed to sign in with Apple. Please try again.');
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        icon: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Icon(
            Icons.apple,
            color: Colors.white,
            size: 24,
          ),
        ),
        label: Text(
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

  // Builds the sign up section
  Widget _buildSignUpSection(Color onSurface) {
    return Column(
      children: [
        LocalizedText(
          AppStrings.dontHaveAccount,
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
              MaterialPageRoute(builder: (context) => const RegisterScreen()),
            );
          },
          child: LocalizedText(
            AppStrings.signup,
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
}
