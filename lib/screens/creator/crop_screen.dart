import 'package:flutter/material.dart';
import 'package:video_editor_2/video_editor.dart';

class CropScreen extends StatelessWidget {
  const CropScreen({super.key, required this.controller, this.forceLandscape = false});

  final VideoEditorController controller;
  final bool forceLandscape;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(children: [
            Row(children: [
              if (!forceLandscape)
                Expanded(
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.exit_to_app),
                    tooltip: 'Leave crop screen',
                  ),
                ),
              const VerticalDivider(endIndent: 22, indent: 22),
              // Expanded(
              //   child: IconButton(
              //     onPressed: () => controller.rotate90Degrees(RotateDirection.left),
              //     icon: const Icon(Icons.rotate_left),
              //     tooltip: 'Rotate unclockwise',
              //   ),
              // ),
              // Expanded(
              //   child: IconButton(
              //     onPressed: () =>
              //         controller.rotate90Degrees(RotateDirection.right),
              //     icon: const Icon(Icons.rotate_right),
              //     tooltip: 'Rotate clockwise',
              //   ),
              // ),
            ]),
            const SizedBox(height: 15),
            Expanded(
              child: CropGridViewer.edit(
                controller: controller,
              ),
            ),
            const SizedBox(height: 15),
            Row(children: [
              if (!forceLandscape)
                Expanded(
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    tooltip: 'Discard changes',
                ),
              ),
              Expanded(
                child: IconButton(
                  onPressed: () {
                    // Return the applied crop
                    controller.applyCacheCrop();
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.check),
                  tooltip: 'Apply crop',
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
} 