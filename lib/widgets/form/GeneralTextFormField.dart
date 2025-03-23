// ignore_for_file: non_constant_identifier_names
// The GeneralTextFormField widget is a customizable text field widget with the following features:
//
// Configurable dimensions (height and width).
// Optional hashtag prefix display.
// Customizable hint text and border radius.
// Optional background color.
// Optional callback function (action) for specific actions on editing completion.
// Multi-line text support.
import 'package:flutter/material.dart';
import '../box/curved_box.dart';

class GeneralTextFormField extends StatefulWidget {
  const GeneralTextFormField({
    super.key,
    required this.TextController,
    required this.hintText,
    required this.radius,
    this.height = 80,
    this.width = 380,
    this.addHashtagPrefixWidgets = false,
    this.action,
    this.maxLines = 1,
    this.maxLength,
    this.color,
    this.hashtags,
    this.onHashtagEntered,
    this.keyboardType = TextInputType.text, // Set default to TextInputType.text
  });

  final TextEditingController TextController;
  final String hintText;
  final double radius;
  final Function? action;
  final double width;
  final double height;
  final bool addHashtagPrefixWidgets;
  final int maxLines;
  final int? maxLength;
  final Color? color;
  final List<String>? hashtags;
  final Function(String)? onHashtagEntered;
  final TextInputType keyboardType;

  @override
  State<GeneralTextFormField> createState() => _GeneralTextFormFieldState();
}

class _GeneralTextFormFieldState extends State<GeneralTextFormField> {
  List<String> hashtags = [];

  @override
  void initState() {
    super.initState();
    if (widget.hashtags != null) {
      hashtags = widget.hashtags!;
    }
  }

  void _onEditingComplete() {
    if (widget.addHashtagPrefixWidgets) {
      String text = widget.TextController.text.trim();
      if (text.isNotEmpty) {
        if (text[0] == '#') text = text.substring(1);
        if (!hashtags.contains(text)) {
          setState(() {
            hashtags.add(text);
            widget.hashtags?.add(text);
            widget.TextController.clear();
          });
          if (widget.onHashtagEntered != null) {
            widget.onHashtagEntered!(text);
          }
        }
      }
    } else if (widget.action != null) {
      widget.action!.call(widget.TextController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: widget.addHashtagPrefixWidgets ? null : widget.width,
      height: widget.height,
      child: TextFormField(
        controller: widget.TextController,
        style: theme.textTheme.bodyLarge!.copyWith(
          fontSize: 16,
          color: Colors.white,
          fontWeight: FontWeight.w300,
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
        maxLines: widget.maxLines,
        maxLength: widget.maxLength,
        keyboardType: widget.keyboardType,
        decoration: InputDecoration(
          prefixIcon: widget.addHashtagPrefixWidgets
              ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: hashtags.isEmpty
                ? const SizedBox.shrink()
                : SizedBox(
              height: 39,
              child: ListView.builder(
                itemCount: hashtags.length,
                shrinkWrap: true,
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: CurvedBox(
                      text: '#${hashtags[index]}',
                      color: const Color(0xFF292929),
                      forSelection: false,
                      horizontalPadding: 14,
                      verticalPadding: 14,
                      radius: 9,
                      action: () {
                        setState(() {
                          hashtags.removeAt(index);
                          widget.hashtags?.removeAt(index);
                        });
                      },
                    ),
                  );
                },
              ),
            ),
          )
              : null,
          fillColor: widget.color ?? const Color(0xFF343434),
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(widget.radius),
            borderSide: BorderSide.none,
          ),
          hintText: widget.hintText,
          hintStyle: theme.textTheme.bodyLarge!.copyWith(
            fontSize: 16,
            color: Colors.white.withOpacity(0.45),
            fontWeight: FontWeight.w300,
            fontFamily: 'GilroyRegular',
            fontFamilyFallback: [
              'Apple Color Emoji', 
              'Segoe UI Emoji', 
              'Noto Color Emoji', 
              'Android Emoji', 
              'EmojiSymbols'
            ],
          ),
          counterText: '', // Hide the built-in counter
        ),
        validator: (text) {
          if ((text == null || text.isEmpty) && !widget.addHashtagPrefixWidgets) {
            return 'This is required!';
          }
          return null;
        },
        onEditingComplete: _onEditingComplete,
      ),
    );
  }
}
