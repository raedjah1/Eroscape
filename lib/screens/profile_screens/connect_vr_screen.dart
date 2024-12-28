import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';

class ConnectVRScreen extends StatefulWidget {
  const ConnectVRScreen({super.key});

  @override
  _ConnectVRScreenState createState() => _ConnectVRScreenState();
}

class _ConnectVRScreenState extends State<ConnectVRScreen> {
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
      appBar: AppBar(
        title: const Text('Connect VR'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Please enter VR code',
              style: theme.textTheme.displayLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter the 5-digit code displayed on your VR device',
              style: theme.textTheme.titleSmall?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(5, (index) => _buildDigitField(index)),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isCodeComplete && !_isLoading ? _verifyCode : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isCodeComplete ? theme.colorScheme.primary : Colors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Continue', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDigitField(int index) {
    return Container(
      width: 50,
      height: 60,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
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
        style: const TextStyle(fontSize: 24),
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
    final result = await profileProvider.verifyVRCode(code);

    setState(() => _isLoading = false);

    if (result['valid'] == true) {
      _showDialog('Success', result['message'] ?? 'VR device connected successfully!', isSuccess: true);
    } else {
      String errorMessage = 'Failed to connect. Please try again.';
      if (result['status'] == 400) {
        if (result['message'] == 'Code is required') {
          errorMessage = 'Please enter a VR code.';
        } else if (result['message'] == 'Invalid VR code') {
          errorMessage = 'The entered code is invalid. Please check and try again.';
        }
      } else if (result['status'] == 500) {
        errorMessage = 'An unexpected error occurred. Please try again later.';
      }
      _showDialog('Error', errorMessage);
    }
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
