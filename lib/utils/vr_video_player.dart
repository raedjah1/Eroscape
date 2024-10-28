import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:video_player_extra/video_player_extra.dart';
import 'package:sensors_plus/sensors_plus.dart';

class VRVideoPlayer extends StatefulWidget {
  final VideoPlayerController controller;
  final int mediaFormat;
  final Function(dynamic)? onError; // Add error callback

  const VRVideoPlayer({
    super.key,
    required this.controller,
    required this.mediaFormat,
    this.onError, // Add to constructor
  });

  @override
  _VRVideoPlayerState createState() => _VRVideoPlayerState();
}

class _VRVideoPlayerState extends State<VRVideoPlayer> {
  double _gyroYaw = 0.0;
  double _gyroPitch = 0.0;
  bool _isTouchRotationEnabled = false;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;

  @override
  void initState() {
    super.initState();
    _initializeGyroscope();
    
    // Add error listener to controller
    widget.controller.addListener(_handleControllerError);
  }

  void _handleControllerError() {
    if (mounted && widget.controller.value.hasError && widget.onError != null) {
      widget.onError!(widget.controller.value.errorDescription);
    }
  }

  @override
  void dispose() {
    _gyroscopeSubscription?.cancel();
    widget.controller.removeListener(_handleControllerError);
    // Remove controller disposal from here since it's managed by parent
    super.dispose();
  }

  void _initializeGyroscope() {
    // Check if gyroscope is available
    gyroscopeEventStream().first.then((_) {
      if (!mounted) return;
      
      // Gyroscope is available, set up the subscription
      _gyroscopeSubscription = gyroscopeEventStream(samplingPeriod: SensorInterval.fastestInterval)
        .listen((GyroscopeEvent event) {
          if (!mounted) return;
          if (!_isTouchRotationEnabled) {
            _updateRotation(event.y, event.x);
          }
        });

    }).catchError((error) {
      // Gyroscope is not available
      print('Gyroscope not available: $error');
    });
  }

  void _updateRotation(double gyroY, double gyroX) {
    if (!mounted) return;
    
    setState(() {
      double sensitivity = 2;
      _gyroYaw -= gyroY * sensitivity;
      _gyroPitch += gyroX * sensitivity;
      
      if (widget.mediaFormat == MediaFormat.VR2D180 || 
          widget.mediaFormat == MediaFormat.VR3D180_OU ||
          widget.mediaFormat == MediaFormat.VR3D180_SBS) {
        _gyroYaw = _gyroYaw.clamp(-90.0, 90.0);
      } else {
        _gyroYaw = _gyroYaw % 360;
      }

      _gyroPitch = max(-45, min(45, _gyroPitch));
      
      if (widget.controller.value.isInitialized) {
        widget.controller.setCameraRotation(0.0, -_gyroPitch, -_gyroYaw);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (_) => setState(() => _isTouchRotationEnabled = true),
      onPanUpdate: (details) {
        if (_isTouchRotationEnabled) {
          _updateRotation(details.delta.dx / 2, details.delta.dy / 2);
        }
      },
      onPanEnd: (_) => setState(() => _isTouchRotationEnabled = false),
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height,
            child: VideoPlayer(widget.controller),
          ),
        ),
      ),
    );
  }
}
