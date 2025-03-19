import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:math' as math;
import '../buttons/SquareIconTextButton.dart';

class DislikeButton extends StatefulWidget {
  final Vision vision;
  final Color activeColor;
  final Color defaultColor;
  final bool isTesting;
  final Function? onDislikeStateChanged;
  final Function? onLikeReset;

  const DislikeButton({
    super.key,
    required this.vision,
    this.activeColor = Colors.red,
    this.defaultColor = Colors.white,
    this.isTesting = false,
    this.onDislikeStateChanged,
    this.onLikeReset,
  });

  @override
  State<DislikeButton> createState() => DislikeButtonState();
}

// Make the state class public for GlobalKey access
class DislikeButtonState extends State<DislikeButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late bool _isDisliked;
  late int _dislikeCount;
  bool _isProcessing = false;
  String? _currentRequestId;
  
  // Timer for debouncing rapid clicks
  Timer? _debounceTimer;
  static const _debounceDuration = Duration(milliseconds: 300); // Shorter for more responsive feel

  @override
  void initState() {
    super.initState();
    _updateStateFromVision();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.2),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.2, end: 1.0),
        weight: 50,
      ),
    ]).animate(_controller);
    
    // Verify dislike state with server after a short delay
    // This helps catch any sync issues that might have occurred previously
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _verifyDislikeState();
      }
    });
  }

  @override
  void didUpdateWidget(DislikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update state if the vision changes or its dislike status changes externally
    if (oldWidget.vision.pk != widget.vision.pk || 
        oldWidget.vision.isDisliked != widget.vision.isDisliked ||
        oldWidget.vision.dislikes != widget.vision.dislikes) {
      print('DislikeButton: State update for vision ${widget.vision.pk} - isDisliked changed from ${oldWidget.vision.isDisliked} to ${widget.vision.isDisliked}, dislikes: ${oldWidget.vision.dislikes} -> ${widget.vision.dislikes}');
      _updateStateFromVision();
    }
  }

  void _updateStateFromVision() {
    _isDisliked = widget.vision.isDisliked;
    _dislikeCount = widget.vision.dislikes;
    print('DislikeButton: Updated state for vision ${widget.vision.pk} - isDisliked: $_isDisliked, dislikeCount: $_dislikeCount');
  }

  // Method to reset the dislike state from outside (called by LikeButton)
  void resetDislikeState() {
    if (_isDisliked) {
      setState(() {
        _isDisliked = false;
        _dislikeCount = math.max(0, _dislikeCount - 1);
        print('DislikeButton: Reset state due to like action - isDisliked: $_isDisliked, dislikeCount: $_dislikeCount');
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  String _formatDislikeCount(int count) {
    if (count < 0) return "0"; // Ensure we never show negative counts
    if (count < 1000) return count.toString();
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
    if (count < 1000000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    return '${(count / 1000000000).toStringAsFixed(1)}B';
  }

  // Add this method to verify dislike state with the server
  Future<void> _verifyDislikeState() async {
    if (!mounted) return;
    
    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      final fixed = await visionProvider.verifyLikeDislikeState(widget.vision.pk);
      if (fixed && mounted) {
        print('DislikeButton: Dislike state was fixed for vision ${widget.vision.pk}');
      }
    } catch (e) {
      print('DislikeButton: Error verifying dislike state: $e');
    }
  }

  Future<void> _handleDislikePressed() async {
    // Skip if testing or already debouncing
    if (widget.isTesting || _debounceTimer?.isActive == true) {
      print('DislikeButton: Skipping dislike action - isTesting: ${widget.isTesting}, debouncing: ${_debounceTimer?.isActive == true}');
      return;
    }

    // Set debounce timer to prevent rapid clicks
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      // This is just to block subsequent requests during debounce period
    });

    // Generate a unique request ID to prevent race conditions
    final requestId = DateTime.now().millisecondsSinceEpoch.toString();
    _currentRequestId = requestId;
    
    if (!mounted) return;
    
    // Store original values for possible rollback
    final originalIsDisliked = _isDisliked;
    final originalDislikeCount = _dislikeCount;

    // IMMEDIATE OPTIMISTIC UPDATE
    // If we're liked, coordinate with the like button before applying our own changes
    if (widget.vision.isLiked && widget.onLikeReset != null) {
      // Notify the like button to reset its state
      widget.onLikeReset!();
    }
    
    // Apply optimistic update immediately for responsive UX
    setState(() {
      _isDisliked = !_isDisliked;
      _dislikeCount += _isDisliked ? 1 : -1;
      if (_dislikeCount < 0) _dislikeCount = 0; // Safety check

      // Don't set isProcessing flag - we want the UI to remain interactive
      print('DislikeButton: Optimistic UI update - isDisliked: $_isDisliked, dislikeCount: $_dislikeCount');
    });

    // Play animation
    _controller.forward(from: 0.0);

    // Notify parent of state change immediately (for optimistic updates in parent)
    if (widget.onDislikeStateChanged != null) {
      widget.onDislikeStateChanged!(_isDisliked);
      print('DislikeButton: Notified parent of optimistic dislike state change to $_isDisliked');
    }

    // Now perform the actual API call in the background
    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      print('DislikeButton: Calling provider dislikeOrUndislikeVision for vision ${widget.vision.pk}');
      final result = await visionProvider.dislikeOrUndislikeVision(widget.vision.pk);
      print('DislikeButton: Provider returned result: $result');

      // Only update UI if response doesn't match our optimistic update
      if (result['success'] && mounted && requestId == _currentRequestId) {
        final serverIsDisliked = (result['message'] ?? '').contains('disliked') && !(result['message'] ?? '').contains('undisliked');
        final serverDislikeCount = result['dislikes'] ?? 0;
        
        if (serverIsDisliked != _isDisliked || serverDislikeCount != _dislikeCount) {
          setState(() {
            _isDisliked = serverIsDisliked;
            _dislikeCount = serverDislikeCount;
            if (_dislikeCount < 0) _dislikeCount = 0; // Safety check
            print('DislikeButton: Correcting state from server - isDisliked: $_isDisliked, dislikeCount: $_dislikeCount');
          });
          
          // Only notify parent if our state changed
          if (widget.onDislikeStateChanged != null && serverIsDisliked != originalIsDisliked) {
            widget.onDislikeStateChanged!(_isDisliked);
          }
        }
      } else if (!result['success'] && mounted && requestId == _currentRequestId) {
        // Revert on failure
        setState(() {
          _isDisliked = originalIsDisliked;
          _dislikeCount = originalDislikeCount;
          print('DislikeButton: Reverting to original state due to failure - isDisliked: $_isDisliked, dislikeCount: $_dislikeCount');
        });
        
        // Notify parent of state change reversion
        if (widget.onDislikeStateChanged != null && _isDisliked != originalIsDisliked) {
          widget.onDislikeStateChanged!(originalIsDisliked);
        }
        
        if (mounted) {
          // Show a subtle error message that doesn't interrupt the user
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed to update dislike status'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      print('DislikeButton: Error processing dislike action: $e');
      
      // Only revert if this is still current operation and we're mounted
      if (mounted && requestId == _currentRequestId) {
        setState(() {
          _isDisliked = originalIsDisliked;
          _dislikeCount = originalDislikeCount;
          print('DislikeButton: Reverting to original state due to error - isDisliked: $_isDisliked, dislikeCount: $_dislikeCount');
        });
        
        // Notify parent of state change reversion
        if (widget.onDislikeStateChanged != null && _isDisliked != originalIsDisliked) {
          widget.onDislikeStateChanged!(originalIsDisliked);
        }
        
        // Show a subtle error message that doesn't interrupt the user
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not update dislike status'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      // Verify state with server regardless, but with a delay to not interfere with UX
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (mounted) {
          _verifyDislikeState();
        } else {
          try {
            final visionProvider = Provider.of<VisionProvider>(context, listen: false);
            visionProvider.verifyLikeDislikeState(widget.vision.pk);
          } catch (e) {
            print('DislikeButton: Error verifying state after operation: $e');
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: SquareIconTextButton(
        icon: Icon(
          _isDisliked ? Icons.thumb_down : Icons.thumb_down_outlined,
          color: _isDisliked ? Theme.of(context).colorScheme.error : Colors.white,
          size: 26,
        ),
        size: 62,
        text: _formatDislikeCount(_dislikeCount),
        onPressed: _isProcessing ? () {} : () => _handleDislikePressed(),
        color: _isDisliked ? Theme.of(context).colorScheme.error.withOpacity(0.35) : null,
        useGradient: true,
        useShadow: false, // Remove excessive shadows
        persistVisibility: true, // Keep this flag to ensure button persists during fade-outs
      ),
    );
  }
} 