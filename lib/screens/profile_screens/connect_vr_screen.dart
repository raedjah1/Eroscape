import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/widgets/common/localized_text.dart';

class ConnectVRScreen extends StatefulWidget {
  const ConnectVRScreen({super.key});

  @override
  _ConnectVRScreenState createState() => _ConnectVRScreenState();
}

class _ConnectVRScreenState extends State<ConnectVRScreen> {
  final List<TextEditingController> _controllers =
      List.generate(5, (_) => TextEditingController());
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
      _isCodeComplete =
          _controllers.every((controller) => controller.text.isNotEmpty);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 360;

    return Scaffold(
      appBar: AppBar(
        title: LocalizedText(AppStrings.connectVR),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: size.height -
                  AppBar().preferredSize.height -
                  MediaQuery.of(context).padding.top,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: size.width * 0.05,
                vertical: size.height * 0.02,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Please enter VR code',
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: isSmallScreen ? 24 : 32,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Enter the 5-digit code displayed on your VR device',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.grey,
                      fontSize: isSmallScreen ? 14 : 16,
                    ),
                  ),
                  SizedBox(height: size.height * 0.05),
                  Center(
                    child: Wrap(
                      spacing: isSmallScreen ? 8 : 15,
                      children: List.generate(
                          5, (index) => _buildDigitField(index, size)),
                    ),
                  ),
                  SizedBox(height: size.height * 0.1),
                  Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: size.width * 0.05),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed:
                            _isCodeComplete && !_isLoading ? _verifyCode : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isCodeComplete
                              ? theme.colorScheme.primary
                              : Colors.grey[300],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                'Continue',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 16 : 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDigitField(int index, Size size) {
    final isSmallScreen = size.width < 360;
    final fieldSize = isSmallScreen ? 45.0 : 55.0;

    return Container(
      width: fieldSize,
      height: fieldSize + 10,
      decoration: BoxDecoration(
        border: Border.all(
          color: _controllers[index].text.isNotEmpty
              ? Theme.of(context).primaryColor
              : Colors.grey[300]!,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(12),
        color: Colors.transparent,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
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
          errorBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
        style: TextStyle(
          fontSize: isSmallScreen ? 20 : 24,
          fontWeight: FontWeight.bold,
        ),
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

    try {
      final profileProvider =
          Provider.of<ProfileProvider>(context, listen: false);
      final result = await profileProvider.verifyVRCode(code);

      if (!mounted) return;

      setState(() => _isLoading = false);

      if (result['valid'] == true) {
        _showDialog(
            'Success', result['message'] ?? 'VR device connected successfully!',
            isSuccess: true);
      } else {
        String errorMessage = 'Failed to connect. Please try again.';
        if (result['status'] == 400) {
          if (result['message'] == 'Code is required') {
            errorMessage = 'Please enter a VR code.';
          } else if (result['message'] == 'Invalid VR code') {
            errorMessage =
                'The entered code is invalid. Please check and try again.';
          }
        } else if (result['status'] == 500) {
          errorMessage =
              'An unexpected error occurred. Please try again later.';
        }
        _showDialog('Error', errorMessage);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showDialog('Error',
          'An unexpected error occurred. Please check your connection and try again.');
    }
  }

  void _showDialog(String title, String message, {bool isSuccess = false}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              if (isSuccess) {
                Navigator.of(context)
                    .pop(); // Return to previous screen on success
              }
            },
            child: Text(
              'OK',
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
