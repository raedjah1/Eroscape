import 'package:flutter/material.dart';
import 'package:pov/themes/constants.dart';

class CreatePollDialog extends StatefulWidget {
  final Function(String question, List<String> options) onCreatePoll;

  const CreatePollDialog({super.key, required this.onCreatePoll});

  @override
  _CreatePollDialogState createState() => _CreatePollDialogState();
}

class _CreatePollDialogState extends State<CreatePollDialog> {
  final TextEditingController _questionController = TextEditingController();
  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Poll Question:',
                  style: textTheme.titleMedium,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            TextField(
              controller: _questionController,
              style: textTheme.bodyLarge?.copyWith(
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
                hintText: 'Type your Question',
                hintStyle: textTheme.bodyLarge?.copyWith(
                  color: Colors.grey,
                  fontFamily: 'GilroyRegular',
                  fontFamilyFallback: [
                    'Apple Color Emoji', 
                    'Segoe UI Emoji', 
                    'Noto Color Emoji', 
                    'Android Emoji', 
                    'EmojiSymbols'
                  ],
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Options:',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...List.generate(4, (index) => _buildOptionField(index, textTheme)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _createPoll,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColorLight,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                'Create Poll',
                style: textTheme.labelLarge?.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionField(int index, TextTheme textTheme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: _optionControllers[index],
        style: textTheme.bodyLarge?.copyWith(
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
          hintText: index > 1 ? 'Option ${index + 1} (Optional)' : 'Option ${index + 1}',
          hintStyle: textTheme.bodyLarge?.copyWith(
            color: Colors.grey,
            fontFamily: 'GilroyRegular',
            fontFamilyFallback: [
              'Apple Color Emoji', 
              'Segoe UI Emoji', 
              'Noto Color Emoji', 
              'Android Emoji', 
              'EmojiSymbols'
            ],
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  void _createPoll() {
    final question = _questionController.text.trim();
    final options = _optionControllers
        .map((controller) => controller.text.trim())
        .where((option) => option.isNotEmpty)
        .toList();

    if (question.isNotEmpty && options.length >= 2) {
      widget.onCreatePoll(question, options);
      Navigator.of(context).pop();
    } else {
      // Show an error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          showCloseIcon: true,
          closeIconColor: Colors.white,
          content: Text(
            'Please enter a question and at least 2 options.',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (var controller in _optionControllers) {
      controller.dispose();
    }
    super.dispose();
  }
}