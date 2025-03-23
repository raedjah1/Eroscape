// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:pov/providers/ProfileProvider.dart';
// import 'package:pov/themes/constants.dart';
// import 'reset_password.dart'; // Step 3

// class VerifyCodeScreen extends StatefulWidget {
//   final String email;
//   const VerifyCodeScreen({Key? key, required this.email}) : super(key: key);

//   @override
//   _VerifyCodeScreenState createState() => _VerifyCodeScreenState();
// }

// class _VerifyCodeScreenState extends State<VerifyCodeScreen> {
//   final _codeController = TextEditingController();
//   bool _isLoading = false;

//   Future<void> _verifyCode() async {
//     final code = _codeController.text.trim();
//     if (code.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please enter the verification code.')),
//       );
//       return;
//     }

//     setState(() => _isLoading = true);

//     try {
//       final profileProvider =
//           Provider.of<ProfileProvider>(context, listen: false);
//       final result = await profileProvider.verifyResetCode(widget.email, code);

//       if (!mounted) return;
//       if (result['success'] == true) {
//         // Navigate to Reset Password Screen
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (_) => ResetPasswordScreen(email: widget.email),
//           ),
//         );
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text(result['message'] ?? 'Failed to verify code')),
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
//           'Verify Code',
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
//                 'Enter the code sent to your email.',
//                 style: TextStyle(
//                   color: onSurface,
//                   fontFamily: 'GilroyMedium',
//                   fontSize: 16,
//                 ),
//               ),
//               const SizedBox(height: 24),
//               TextField(
//                 controller: _codeController,
//                 style: const TextStyle(color: Colors.white),
//                 decoration: InputDecoration(
//                   hintText: 'Verification Code',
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
//                   onPressed: _isLoading ? null : _verifyCode,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: primaryColorLight,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                   ),
//                   child: _isLoading
//                       ? const CircularProgressIndicator(color: Colors.white)
//                       : const Text(
//                           'Verify',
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
