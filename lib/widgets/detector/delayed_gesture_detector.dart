// Delayed Execution: The widget ensures that multiple taps do not trigger the callback function multiple times.
// State Management: Uses a state variable _isRunning to keep track of whether the callback is currently executing.
// Gesture Handling: Uses GestureDetector to handle tap gestures and execute the callback with a delay.


import 'package:flutter/material.dart';

class DelayedGestureDetector extends StatefulWidget {
  final Future<void> Function() onTap;
  final Widget child;

  const DelayedGestureDetector({
    required this.child,
    required this.onTap,
    super.key,
  });

  @override
  State<DelayedGestureDetector> createState() => _DelayedGestureDetectorState();
}

class _DelayedGestureDetectorState extends State<DelayedGestureDetector> {
  bool _isRunning = false;

  void _handleTap() async {
    if (_isRunning) {
      return; // If callback is already running, ignore new taps
    }

    setState(() {
      _isRunning = true;
    });

    try {
      await widget.onTap(); // Execute the onTap callback
    } catch (error) {
      // Handle error if needed
    }

    setState(() {
      _isRunning = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          widget.child,
          if (_isRunning)
            const Positioned(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                strokeWidth: 2.0,
              ),
            ),
        ],
      ),
    );
  }
}
