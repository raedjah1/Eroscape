import 'package:flutter/material.dart';

class ChatInput extends StatefulWidget {
  final Function(String) onSendMessage;
  final Function()? onTipPressed;

  const ChatInput({
    super.key,
    required this.onSendMessage,
    this.onTipPressed,
  });

  @override
  State<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput> {
  final TextEditingController _controller = TextEditingController();
  bool _isComposing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSubmitted(String text) {
    if (text.isEmpty) return;
    
    widget.onSendMessage(text);
    _controller.clear();
    setState(() {
      _isComposing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          // Text Input
          Expanded(
            child: TextField(
              controller: _controller,
              onChanged: (text) {
                setState(() {
                  _isComposing = text.isNotEmpty;
                });
              },
              onSubmitted: _handleSubmitted,
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'GilroyRegular',
                height: 1.3,
                fontFamilyFallback: [
                  'Apple Color Emoji', 
                  'Segoe UI Emoji', 
                  'Noto Color Emoji', 
                  'Android Emoji', 
                  'EmojiSymbols'
                ],
              ),
              keyboardType: TextInputType.text,
              decoration: InputDecoration(
                hintText: 'Type to chat...',
                hintStyle: TextStyle(
                  color: Colors.white54,
                  fontFamily: 'GilroyRegular',
                  fontFamilyFallback: [
                    'Apple Color Emoji', 
                    'Segoe UI Emoji', 
                    'Noto Color Emoji', 
                    'Android Emoji', 
                    'EmojiSymbols'
                  ],
                ),
                border: InputBorder.none,
              ),
            ),
          ),

          // Send Button
          if (_isComposing)
            IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: () => _handleSubmitted(_controller.text),
            ),

          // Tip Button
          if (widget.onTipPressed != null)
            IconButton(
              icon: const Icon(Icons.attach_money, color: Colors.white),
              onPressed: widget.onTipPressed,
            ),
        ],
      ),
    );
  }
} 