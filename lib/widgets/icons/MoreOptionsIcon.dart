/// A sub-widget for displaying the more options icon.
/// This widget handles the display and interaction for the more
/// options button, which triggers a modal when tapped.
library;

import 'package:flutter/material.dart';

class MoreOptionsIcon extends StatelessWidget {
  final Function? modal;

  const MoreOptionsIcon({super.key, 
    this.modal,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: modal != null ? () => modal!.call() : null,
      child: const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: Icon(Icons.more_vert, color: Colors.white54),
      ),
    );
  }
}
