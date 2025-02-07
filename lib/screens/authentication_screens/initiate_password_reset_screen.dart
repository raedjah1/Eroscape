// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:pov/providers/ProfileProvider.dart';
// import 'package:pov/themes/constants.dart';
// import 'verify_code_screen.dart'; // We'll navigate to the VerifyCodeScreen next

// class InitiatePasswordResetScreen extends StatefulWidget {
//   const InitiatePasswordResetScreen({Key? key}) : super(key: key);

//   @override
//   _InitiatePasswordResetScreenState createState() =>
//       _InitiatePasswordResetScreenState();
// }

// class _InitiatePasswordResetScreenState
//     extends State<InitiatePasswordResetScreen> {
//   final _emailController = TextEditingController();
//   bool _isLoading = false;

//   Future<void> _sendVerificationCode() async {
//     final email = _emailController.text.trim();
//     if (email.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please enter an email.')),
//       );
//       return;
//     }

//     setState(() => _isLoading = true);

//     try {
//       final profileProvider =
//           Provider.of<ProfileProvider>(context, listen: false);
//       final result = await profileProvider.initiatePasswordReset(email);

//       if (!mounted) return;
//       if (result['success'] == true) {
//         // Code sent successfully - navigate to the VerifyCodeScreen
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => VerifyCodeScreen(email: email),
//           ),
//         );
//       } else {
//         // Show error from backend
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text(result['message'] ?? 'Failed to send code.')),
//         );
//       }
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final onSurface = Theme.of(context).colorScheme.onSurface;
//     final surface = Theme.of(context).colorScheme.surface;

//     return Scaffold(
//       backgroundColor: surface,
//       appBar: AppBar(
//         backgroundColor: surface,
//         title: Text(
//           'Forgot Password',
//           style: TextStyle(
//             color: onSurface,
//             fontFamily: 'GilroyBold',
//             fontSize: 20,
//           ),
//         ),
//         leading: BackButton(color: onSurface),
//       ),
//       body: SafeArea(
//         child: Padding(
//           padding: const EdgeInsets.all(24.0),
//           child: Column(
//             children: [
//               Text(
//                 'Enter your email below, and we’ll send a verification code.',
//                 style: TextStyle(
//                   color: onSurface,
//                   fontFamily: 'GilroyMedium',
//                   fontSize: 16,
//                 ),
//               ),
//               const SizedBox(height: 24),
//               TextField(
//                 controller: _emailController,
//                 style: const TextStyle(color: Colors.white),
//                 decoration: InputDecoration(
//                   hintText: 'Email Address',
//                   hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
//                   filled: true,
//                   fillColor: const Color(0xFF343434),
//                   border: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(8),
//                     borderSide: BorderSide.none,
//                   ),
//                   contentPadding:
//                       const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
//                 ),
//               ),
//               const SizedBox(height: 32),
//               SizedBox(
//                 width: double.infinity,
//                 height: 62,
//                 child: ElevatedButton(
//                   onPressed: _isLoading ? null : _sendVerificationCode,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: primaryColorLight,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                   ),
//                   child: _isLoading
//                       ? const CircularProgressIndicator(color: Colors.white)
//                       : const Text(
//                           'Send Code',
//                           style: TextStyle(
//                             fontFamily: 'GilroyBold',
//                             fontSize: 16,
//                             color: Colors.white,
//                           ),
//                         ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
