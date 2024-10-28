import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:provider/provider.dart';

class TwoFactorVerificationScreen extends StatefulWidget {
  final String phoneNumber;

  const TwoFactorVerificationScreen({Key? key, required this.phoneNumber}) : super(key: key);

  @override
  _TwoFactorVerificationScreenState createState() => _TwoFactorVerificationScreenState();
}

class _TwoFactorVerificationScreenState extends State<TwoFactorVerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(5, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(5, (_) => FocusNode());
  bool _isLoading = false;
  bool _isCodeComplete = false;

  @override
  void initState() {
    super.initState();
    for (var controller in _controllers) {
      controller.addListener(_checkCodeCompletion);
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.removeListener(_checkCodeCompletion);
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _checkCodeCompletion() {
    setState(() {
      _isCodeComplete = _controllers.every((controller) => controller.text.isNotEmpty);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Text(
                'Please enter the code',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'sent to your number',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Just a quick verification',
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (index) => _buildDigitField(index)),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: _resendCode,
                child: RichText(
                  text: TextSpan(
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
                    children: [
                      const TextSpan(text: "Didn't receive a text? "),
                      const TextSpan(
                        text: "Resend text",
                        style: TextStyle(color: Colors.green),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _cancelVerification,
                child: const Text(
                  'Cancel Verification',
                  style: TextStyle(color: Colors.red),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isCodeComplete && !_isLoading ? _verifyCode : null,
                  child: const Text('Continue', style: TextStyle(fontSize: 18)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    disabledBackgroundColor: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDigitField(int index) {
    return Container(
      width: 50,
      height: 60,
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(10),
      ),
      child: TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
        ),
        style: const TextStyle(fontSize: 24, color: Colors.white),
        onChanged: (value) {
          if (value.isNotEmpty) {
            if (index < 4) {
              _focusNodes[index + 1].requestFocus();
            } else {
              _focusNodes[index].unfocus();
            }
          } else if (value.isEmpty && index > 0) {
            _focusNodes[index - 1].requestFocus();
          }
        },
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],
      ),
    );
  }

  void _verifyCode() async {
    String code = _controllers.map((controller) => controller.text).join();
    if (code.length != 5) {
      _showDialog('Error', 'Please enter a 5-digit code');
      return;
    }

    setState(() => _isLoading = true);

    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    final result = await profileProvider.verifyTwoFactorAuth(code);

    setState(() => _isLoading = false);

    if (result['success']) {
      _showDialog('Success', 'Two-factor authentication enabled successfully', isSuccess: true);
    } else {
      _showDialog('Error', result['message'] ?? 'Verification failed. Please try again.');
    }
  }

  void _resendCode() async {
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    final result = await profileProvider.initiateTwoFactorAuth(widget.phoneNumber);
    if (result['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification code resent successfully')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Failed to resend verification code')),
      );
    }
  }

  void _cancelVerification() {
    Navigator.of(context).pop();
  }

  void _showDialog(String title, String message, {bool isSuccess = false}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              if (isSuccess) {
                Navigator.of(context).pop(); // Return to previous screen on success
              }
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
