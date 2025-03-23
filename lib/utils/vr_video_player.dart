import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:video_player_extra/video_player_extra.dart';
import 'package:sensors_plus/sensors_plus.dart';

class VRVideoPlayer extends StatefulWidget {
  final VideoPlayerController controller;
  final int mediaFormat;
  final Function(dynamic)? onError;
  final bool fullscreen;
  final VoidCallback? onFirstInteraction;

  const VRVideoPlayer({
    super.key,
    required this.controller,
    required this.mediaFormat,
    this.onError,
    this.fullscreen = false,
    this.onFirstInteraction,
  });

  @override
  VRVideoPlayerState createState() => VRVideoPlayerState();
}

class VRVideoPlayerState extends State<VRVideoPlayer> with SingleTickerProviderStateMixin {
  static const double GYRO_SENSITIVITY = 1.5;
  static const double SWIPE_THRESHOLD = 20.0; // Minimum swipe distance to start VR rotation

  double _gyroYaw = 0.0;
  double _gyroPitch = 0.0;
  bool _isTouchRotationEnabled = false;
  bool _isGyroscopeEnabled = false;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;
  
  // Add these variables for swipe detection
  bool _hasInitialSwipe = false;
  Offset _initialSwipePosition = Offset.zero;
  bool _isVerticalScroll = false;

  // Add animation controller
  late AnimationController _recenterController;
  late Animation<double> _yawAnimation;
  late Animation<double> _pitchAnimation;

  bool get isGyroscopeEnabled => _isGyroscopeEnabled;

  bool toggleGyroscope() {
    setState(() {
      _isGyroscopeEnabled = !_isGyroscopeEnabled;
      if (_isGyroscopeEnabled) {
        _initializeGyroscope();
      } else {
        _gyroscopeSubscription?.cancel();
        _gyroscopeSubscription = null;
      }
    });
    return _isGyroscopeEnabled;
  }

  @override
  void initState() {
    super.initState();
    _initializeGyroscope();

    print('initState VRVideoPlayer');
    
    // Initialize animation controller
    _recenterController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    // Add error listener to controller
    widget.controller.addListener(_handleControllerError);
  }

  void recenterView() {
    if (!mounted) return;
    
    // Create animations from current values to 0
    _yawAnimation = Tween<double>(
      begin: _gyroYaw,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _recenterController,
      curve: Curves.easeOutCubic,
    ));

    _pitchAnimation = Tween<double>(
      begin: _gyroPitch,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _recenterController,
      curve: Curves.easeOutCubic,
    ));

    // Add listener to update camera rotation during animation
    _recenterController.addListener(() {
      setState(() {
        _gyroYaw = _yawAnimation.value;
        _gyroPitch = _pitchAnimation.value;
        if (widget.controller.value.isInitialized) {
          widget.controller.setCameraRotation(0.0, -_pitchAnimation.value, -_yawAnimation.value);
        }
      });
    });

    // Reset and start animation
    _recenterController.reset();
    _recenterController.forward();
  }

  void _handleControllerError() {
    if (mounted && widget.controller.value.hasError && widget.onError != null) {
      widget.onError!(widget.controller.value.errorDescription);
    }
  }

  @override
  void dispose() {
    _recenterController.dispose();
    _gyroscopeSubscription?.cancel();
    widget.controller.removeListener(_handleControllerError);
    super.dispose();
  }

  void _initializeGyroscope() {
    // Cancel existing subscription if any
    _gyroscopeSubscription?.cancel();
    _gyroscopeSubscription = null;

    if (!_isGyroscopeEnabled) return;

    // Check if gyroscope is available
    gyroscopeEventStream().first.then((_) {
      if (!mounted || !_isGyroscopeEnabled) return;
      
      // Gyroscope is available, set up the subscription
      _gyroscopeSubscription = gyroscopeEventStream(samplingPeriod: SensorInterval.fastestInterval)
        .listen((GyroscopeEvent event) {
          if (!mounted || !_isGyroscopeEnabled) return;
          if (!_isTouchRotationEnabled) {
            _updateRotation(event.y, event.x);
          }
        });

    }).catchError((error) {
      // Gyroscope is not available
      print('Gyroscope not available: $error');
    });
  }

  void _updateRotation(double gyroY, double gyroX, {bool isTouch = false}) {
    if (!mounted) return;
    
    setState(() {
      double sensitivity = GYRO_SENSITIVITY;
      _gyroYaw -= gyroY * sensitivity;
      _gyroPitch += gyroX * sensitivity;

      if(isTouch)
      {
              if (widget.mediaFormat == MediaFormat.VR2D180 || 
                widget.mediaFormat == MediaFormat.VR3D180_OU ||
                widget.mediaFormat == MediaFormat.VR3D180_SBS) {
                _gyroYaw = _gyroYaw.clamp(-90.0, 90.0);
                _gyroPitch = _gyroPitch.clamp(-90.0, 90.0);
            } else {
              if(widget.fullscreen) {
                _gyroYaw = _gyroYaw % 360;
              } else {
                _gyroPitch = _gyroPitch.clamp(-90.0, 90.0);
              }
            }

            if(widget.fullscreen) {
              _gyroPitch = max(-45, min(45, _gyroPitch));
            } else {
             // _gyroYaw = max(-45, min(45, _gyroYaw));
            }
      } else {      
            if (widget.mediaFormat == MediaFormat.VR2D180 || 
                widget.mediaFormat == MediaFormat.VR3D180_OU ||
                widget.mediaFormat == MediaFormat.VR3D180_SBS) {
              if(widget.fullscreen) {
                _gyroPitch = _gyroPitch.clamp(-90.0, 90.0);
              } else {
                _gyroYaw = _gyroYaw.clamp(-90.0, 90.0);
              }
            } else {
              if(widget.fullscreen) {
                _gyroPitch = _gyroPitch % 360;
              } else {
                _gyroYaw = _gyroYaw % 360;
              }
            }

            if(!widget.fullscreen) {
              //_gyroYaw = max(-45, min(45, _gyroYaw));
            } else {
              _gyroPitch = max(-45, min(45, _gyroPitch));
            }
      }
      
      if (widget.controller.value.isInitialized) {
        if (isTouch) {
          if (widget.fullscreen) {
            widget.controller.setCameraRotation(0.0, _gyroPitch, -_gyroYaw);
          } else {
            widget.controller.setCameraRotation(0.0, _gyroPitch, -_gyroYaw);
          }
        } else {
          if (widget.fullscreen) {
            widget.controller.setCameraRotation(0.0, -_gyroYaw, -_gyroPitch);
          } else {
            widget.controller.setCameraRotation(0.0, -_gyroPitch, _gyroYaw);
          }
        }
      }
    });
  }

  void _resetSwipeState() {
    _hasInitialSwipe = false;
    _isTouchRotationEnabled = false;
    _initialSwipePosition = Offset.zero;
    _isVerticalScroll = false;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (details) {
        _initialSwipePosition = details.localPosition;
        _hasInitialSwipe = false;
        _isVerticalScroll = false;
      },
      onPanUpdate: (details) {
        if (!_hasInitialSwipe) {
          // Calculate the distance from initial touch
          final dx = details.localPosition.dx - _initialSwipePosition.dx;
          final dy = details.localPosition.dy - _initialSwipePosition.dy;
          
          // Determine if this is a horizontal or vertical swipe
          if (dx.abs() > SWIPE_THRESHOLD || dy.abs() > SWIPE_THRESHOLD) {
            _hasInitialSwipe = true;
            _isVerticalScroll = dy.abs() > dx.abs();
            
            if (!_isVerticalScroll) {
              // Horizontal swipe - enable VR rotation
              setState(() => _isTouchRotationEnabled = true);
              widget.onFirstInteraction?.call();
            }
          }
        } else if (_isTouchRotationEnabled && !_isVerticalScroll) {
          // Only update VR rotation if we're in rotation mode
          _updateRotation(details.delta.dx / 2, details.delta.dy / 2, isTouch: true);
        }
      },
      onPanEnd: (_) => _resetSwipeState(),
      onPanCancel: () => _resetSwipeState(),
      child: Stack(
        children: [
          RepaintBoundary(
            child: widget.fullscreen
                ? (widget.controller.value.isInitialized
                    ? SizedBox.expand(
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: 1024,
                            height: 796,
                            child: VideoPlayer(widget.controller),
                          ),
                        ),
                      )
                    : Container(color: Colors.black))
                : SizedBox.expand(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: 796,
                        height: 1024,
                        child: VideoPlayer(widget.controller),
                      ),
                    ),
                  ),
          ),
          // Buffering indicator - using controller value directly
          if (widget.controller.value.isBuffering)
            const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
