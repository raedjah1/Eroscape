import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pov/screens/authentication_screens/register_screen.dart';
import 'package:pov/screens/authentication_screens/HashTagScreen.dart'; //testing
import 'package:pov/screens/profile_screens/upload_profile_picture_screen.dart'; //testing
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/themes/constants.dart'; // Import constants if needed
import 'package:pov/services/api/auth_service.dart'; // Import AuthService
import 'package:pov/services/api/api_integration_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Import APIIntegrationService

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthService _authService = AuthService(APIIntegrationService());
  bool _obscureText = true;

  void _login() async {
    final response = await _authService.signIn(
      _emailController.text,
      _passwordController.text,
    );

    if (!mounted) return; // Check if the widget is still mounted

    if (response.containsKey('error')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'])),
      );
    } else {
      final String token = response['token'];
      final String username = response['username']; // Get the username
      final apiService =
          Provider.of<APIIntegrationService>(context, listen: false);

      // Save token and username to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);
      await prefs.setString('username', username); // Save the username

      // Update the API service with the new token
      apiService.token = token;

      // Navigate to the next screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomeScreen()),
      );
    }
  }

  void _loginGoogle(String token) async {
    final response = await _authService.signInGoogle(token);

    if (!mounted) return;

    if (response.containsKey('error')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'])),
      );
    } else {
      final String token = response['token'];
      final apiService =
          Provider.of<APIIntegrationService>(context, listen: false);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);

      apiService.token = token;

      if (response.containsKey('username') && !response['username'].contains('@')) {
        final String username = response['username'];
        await prefs.setString('username', username);
        
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => UploadProfilePictureScreen()),
        );
      }
    }
  }

  void _loginFacebook(Map<String, dynamic> userData) async {
    final response = await _authService.signInFacebook(userData);

    print('Facebook:');
    print(response);

    if (!mounted) return;

    if (response.containsKey('error')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'])),
      );
    } else {
      final String token = response['token'];
      final apiService =
          Provider.of<APIIntegrationService>(context, listen: false);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);

      apiService.token = token;

      if (response.containsKey('username') && !response['username'].contains('@')) {
        final String username = response['username'];
        await prefs.setString('username', username);

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => UploadProfilePictureScreen()),
        );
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 10),
                Image.asset(
                  'assets/images/logo.png',
                  width: 288,
                  height: 207,
                ),
                const SizedBox(height: 0),
                Text(
                  'Welcome',
                  style: TextStyle(
                    fontFamily: 'GilroyBold',
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Let\'s Get Started with Login',
                  style: TextStyle(
                    fontFamily: 'GilroyMedium',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: onSurface,
                  ),
                ),
                const SizedBox(height: 40),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Email',
                    style: TextStyle(
                      fontFamily: 'GilroyMedium',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: onSurface,
                    ),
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
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 20),
                      border: InputBorder.none,
                      hintText: 'Enter your Email here',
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
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Password',
                    style: TextStyle(
                      fontFamily: 'GilroyMedium',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: onSurface,
                    ),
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
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 20),
                      border: InputBorder.none,
                      hintText: 'Enter Password here',
                      hintStyle: TextStyle(
                        fontFamily: 'GilroyMedium',
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.45),
                      ),
                      suffixIcon: GestureDetector(
                        onTap: () {
                          setState(() {
                            _obscureText = !_obscureText;
                          });
                        },
                        child: Icon(
                          _obscureText
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: Colors.white.withOpacity(0.7),
                        ),
                      ),
                    ),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () {
                    // Navigate to Forgot Password screen
                  },
                  child: const Center(
                    child: Text(
                      'Forgot Password',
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
                    child: const Text(
                      'Login',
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
                Text(
                  'or continue with',
                  style: TextStyle(
                    fontFamily: 'GilroySemiBold',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: onSurface,
                  ),
                ),
                const SizedBox(height: 20),
                // Add social login buttons here
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () async {
                          final GoogleSignIn googleSignIn = GoogleSignIn();

                          try {
                            final GoogleSignInAccount? googleUser =
                                await googleSignIn.signIn();
                            if (googleUser != null) {
                              final GoogleSignInAuthentication googleAuth =
                                  await googleUser.authentication;
                              final String? token = googleAuth.idToken;
                              if (token != null) {
                                _loginGoogle(token);
                              } else {
                                // Handle the case when token is null
                                print('Failed to get Google sign-in token');
                              }
                            }
                          } catch (error) {
                            print('Error during Google sign-in: $error');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.black,
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                          minimumSize: const Size(160, 100), // Updated height
                        ),
                        icon: Image.asset(
                          'assets/images/google_icon.png',
                          height: 24,
                        ),
                        label: const Text(
                          'Google',
                          style: TextStyle(
                            fontFamily: 'GilroyMedium',
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      ElevatedButton.icon(
                        onPressed: () async {
                          final LoginResult result = await FacebookAuth.instance
                              .login(
                                  permissions: ['email', 'public_profile'],
                                  loginTracking: LoginTracking.enabled);

                          if (result.status == LoginStatus.success) {
                            final userData = await FacebookAuth.instance.getUserData();
                            _loginFacebook(userData);
                          } else {
                            print('Facebook login failed: ${result.message}');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                          minimumSize: const Size(160, 100), // Updated height
                        ),
                        icon: Image.asset(
                          'assets/images/facebook_icon.jpg',
                          height: 24,
                        ),
                        label: const Text(
                          'Facebook',
                          style: TextStyle(
                            fontFamily: 'GilroyMedium',
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Column(
                  children: [
                    Text(
                      'Don’t have an account ?',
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
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const RegisterScreen()),
                        );
                        // Navigate to Sign Up screen
                      },
                      child: const Text(
                        'Sign Up',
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
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SuccessScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'Login Successful!',
          style: TextStyle(
            fontFamily: 'GilroyBold',
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
      ),
    );
  }
}
