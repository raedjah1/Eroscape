// The CurvedBox widget is used to display a text inside a box with rounded corners. It supports the following features:
//
// Text Display: Displays the provided text.
// Selection: Changes the color when selected.
// Customizable: Allows customization of border radius, padding, and color.
// Action Callback: Executes a provided function when tapped.
// For Selection: Optionally used for selection purposes.

import 'package:flutter/material.dart';

class CurvedBox extends StatefulWidget {
  final String text;
  final bool selected;
  final Function? action;
  final bool forSelection;
  final double radius;
  final Color? color;
  final double verticalPadding;
  final double horizontalPadding;

  CurvedBox({
    required this.text,
    this.selected = false,
    this.action,
    this.forSelection = true,
    this.radius = 53,
    this.color,
    this.verticalPadding = 15,
    this.horizontalPadding = 30,
    Key? key,
  }) : super(key: key);

  @override
  State<CurvedBox> createState() => _CurvedBoxState();
}

class _CurvedBoxState extends State<CurvedBox> {
  late bool isSelected;

  @override
  void initState() {
    super.initState();
    isSelected = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () {
        if (widget.forSelection) {
          setState(() {
            isSelected = !isSelected;
          });
        }
        if (widget.action != null) {
          widget.action!();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          color: isSelected ? theme.primaryColor : widget.color ?? const Color(0xFF343434),
        ),
        padding: EdgeInsets.symmetric(
          vertical: widget.verticalPadding,
          horizontal: widget.horizontalPadding,
        ),
        child: Text(
          widget.text,
          style: theme.textTheme.bodyMedium!.copyWith(
            fontSize: 15,
            color: const Color(0xFFF5FCFF),
          ),
        ),
      ),
    );
  }
}
