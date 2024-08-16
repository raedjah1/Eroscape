import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:pov/screens/spectator_screens/home_screen.dart';
import 'package:pov/themes/constants.dart'; // Import constants if needed
import 'package:pov/services/api/auth_service.dart'; // Import AuthService
import 'package:pov/services/api/api_integration_service.dart'; // Import APIIntegrationService
import 'login_screen.dart'; // Import LoginScreen
import 'package:email_validator/email_validator.dart'; // Add email validator package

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
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final AuthService _authService = AuthService(APIIntegrationService());

  final _formKey = GlobalKey<FormState>();

  void _register() async {
    if (_formKey.currentState!.validate()) {
      final response = await _authService.register(
        _usernameController.text,
        _firstNameController.text,
        _lastNameController.text,
        _emailController.text,
        _passwordController.text,
        _confirmPasswordController.text,
      );

      if (response.containsKey('error')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'])),
        );
      } else {
        // Navigate to a success screen or login screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => HomeScreen()),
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 0),
                  Image.asset(
                    'assets/images/logo.png',
                    width: 288,
                    height: 207,
                  ),
                  const SizedBox(height: 0),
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
                  const SizedBox(height: 30),
                  _buildTextField('First Name', _firstNameController, surface, Colors.white),
                  const SizedBox(height: 20),
                  _buildTextField('Last Name', _lastNameController, surface, Colors.white),
                  const SizedBox(height: 20),
                  _buildTextField('Email Address', _emailController, surface, Colors.white, isEmail: true),
                  const SizedBox(height: 20),
                  _buildTextField('Username', _usernameController, surface, Colors.white),
                  const SizedBox(height: 20),
                  _buildTextField('Password', _passwordController, surface, Colors.white, isPassword: true),
                  const SizedBox(height: 20),
                  _buildTextField('Confirm Password', _confirmPasswordController, surface, Colors.white, isPassword: true),
                  const SizedBox(height: 30),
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
                      child: const Text(
                        'Create your Account',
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
                          onPressed: () {
                            // Add Google login functionality here
                          },
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.black,
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            minimumSize: const Size(160, 100), // Adjusted height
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
                          onPressed: () {
                            // Add Facebook login functionality here
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            minimumSize: const Size(160, 100), // Adjusted height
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () {
                          // Navigate to Privacy Policy
                        },
                        child: Text(
                          'View Privacy Policy',
                          style: TextStyle(
                            fontFamily: 'GilroyRegular',
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: primaryColorLight.withOpacity(0.75),
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          // Navigate to Terms of Use
                        },
                        child: Text(
                          'View Terms of Use',
                          style: TextStyle(
                            fontFamily: 'GilroyRegular',
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: primaryColorLight.withOpacity(0.75),
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Column(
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
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => LoginScreen()),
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
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, Color surface, Color onSurface, {bool isPassword = false, bool isEmail = false}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF343434),
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter $label';
          }
          if (isEmail && !EmailValidator.validate(value)) {
            return 'Please enter a valid email address';
          }
          return null;
        },
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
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

class SuccessScreen extends StatelessWidget {
  const SuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'Registration Successful!',
          style: TextStyle(
            fontFamily: 'GilroyBold',
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}


