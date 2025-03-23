/// A sub-widget for displaying the background container of a vision block.
/// This widget includes the main background styling and combines the
/// info column and more options icon.
library;

import 'package:flutter/material.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/widgets/columns/InfoColumn.dart';
import 'package:pov/widgets/icons/MoreOptionsIcon.dart';

class BackgroundContainer extends StatelessWidget {
  final double height;
  final double width;
  final Vision vision;
  final Function? modal;
  final bool preview;

  const BackgroundContainer({super.key, 
    required this.height,
    required this.width,
    required this.vision,
    this.modal,
    this.preview = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width + 10,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: const Color(0xFF343434),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InfoColumn(vision: vision, preview: preview),
            MoreOptionsIcon(modal: modal),
          ],
        ),
      ),
    );
  }
}
