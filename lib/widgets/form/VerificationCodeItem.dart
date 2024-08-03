// VerificationCodeItem:
//
// Purpose: An input field for entering a verification code, often used in authentication flows.
// Features:
// Input fields for each digit of the code.
// Automatic focus change to the next field upon entering a digit.
// Validation to ensure the code is complete.
import 'package:flutter/material.dart';

class VerificationCodeItem extends StatefulWidget {
  final int codeLength;
  final Function(String) onCompleted;

  const VerificationCodeItem({
    super.key,
    this.codeLength = 6,
    required this.onCompleted,
  });

  @override
  _VerificationCodeItemState createState() => _VerificationCodeItemState();
}

class _VerificationCodeItemState extends State<VerificationCodeItem> {
  final List<TextEditingController> _controllers = [];
  final List<FocusNode> _focusNodes = [];

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < widget.codeLength; i++) {
      _controllers.add(TextEditingController());
      _focusNodes.add(FocusNode());
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var focusNode in _focusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _onChanged(int index, String value) {
    if (value.length == 1) {
      if (index < widget.codeLength - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
        final code = _controllers.map((controller) => controller.text).join();
        widget.onCompleted(code);
      }
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(widget.codeLength, (index) {
        return SizedBox(
          width: 40,
          child: TextField(
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            maxLength: 1,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              counterText: '',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onChanged: (value) => _onChanged(index, value),
          ),
        );
      }),
    );
  }
}
