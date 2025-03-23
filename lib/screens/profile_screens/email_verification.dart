import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:provider/provider.dart';
import 'dart:async';

class EmailVerificationScreen extends StatefulWidget {
  final String email;
  final int requestId;

  const EmailVerificationScreen({
    super.key, 
    required this.email,
    required this.requestId,
  });

  @override
  _EmailVerificationScreenState createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(5, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(5, (_) => FocusNode());
  bool _isLoading = false;
  bool _isCodeComplete = false;
  Timer? _resendTimer;
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    for (var controller in _controllers) {
      controller.addListener(_checkCodeCompletion);
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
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

  void _startResendTimer() {
    setState(() => _remainingSeconds = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _resendTimer?.cancel();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Text(
                'Please enter the code',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'sent to your email',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Just a quick verification',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (index) => _buildDigitField(index)),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: _remainingSeconds > 0 ? null : _resendCode,
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: _remainingSeconds > 0 ? theme.colorScheme.onSurface.withOpacity(0.7) : theme.colorScheme.onSurface,
                    ),
                    children: [
                      const TextSpan(text: "Didn't receive the code? "),
                      TextSpan(
                        text: _remainingSeconds > 0 
                            ? "Resend in ${_remainingSeconds}s"
                            : "Resend code",
                        style: TextStyle(
                          color: _remainingSeconds > 0 ? theme.colorScheme.onSurface.withOpacity(0.7) : theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: _cancelVerification,
                      child: Text(
                        'Cancel Verification',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isCodeComplete && !_isLoading ? _verifyCode : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          disabledBackgroundColor: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(color: Colors.white),
                              )
                            : const Text('Continue', style: TextStyle(fontSize: 18)),
                      ),
                    ),
                  ],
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
      width: 55,
      height: 65,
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
    final result = await profileProvider.verifyEmail(
      code: code,
      email: widget.email,
      requestId: widget.requestId.toString(),
    );

    setState(() => _isLoading = false);

    if (result['success']) {
      _showDialog('Success', 'Email verified successfully', isSuccess: true);
    } else {
      _showDialog('Error', result['message'] ?? 'Verification failed. Please try again.');
    }
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 20),
              const Text("Resending code..."),
            ],
          ),
        );
      },
    );
  }

  void _resendCode() async {
    if (_remainingSeconds > 0) return;
    
    _showLoadingDialog();
    _startResendTimer();

    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    final result = await profileProvider.resendEmailVerificationCode(widget.email);

    if (!mounted) return;
    Navigator.of(context).pop(); // Dismiss loading dialog

    if (result['success']) {
      // Update the request ID with the new one
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => EmailVerificationScreen(
            email: widget.email,
            requestId: int.parse(result['request_id'].toString()),
          ),
        ),
      );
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
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              if (isSuccess) {
                Navigator.of(context).pop({'success': true});
              }
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
