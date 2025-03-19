import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:math' as math;
import '../buttons/SquareIconTextButton.dart';

class LikeButton extends StatefulWidget {
  final Vision vision;
  final Color activeColor;
  final Color defaultColor;
  final bool isTesting;
  final Function? onLikeStateChanged;
  final Function? onDislikeReset;

  const LikeButton({
    super.key,
    required this.vision,
    this.activeColor = Colors.red,
    this.defaultColor = Colors.white,
    this.isTesting = false,
    this.onLikeStateChanged,
    this.onDislikeReset,
  });

  @override
  State<LikeButton> createState() => LikeButtonState();
}

// Make the state class public for GlobalKey access
class LikeButtonState extends State<LikeButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late bool _isLiked;
  late int _likeCount;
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
    
    // Verify like state with server after a short delay
    // This helps catch any sync issues that might have occurred previously
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _verifyLikeState();
      }
    });
  }

  @override
  void didUpdateWidget(LikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update state if the vision changes or if its like status changes externally
    if (oldWidget.vision.pk != widget.vision.pk || 
        oldWidget.vision.isLiked != widget.vision.isLiked ||
        oldWidget.vision.likes != widget.vision.likes) {
      print('LikeButton: State update for vision ${widget.vision.pk} - isLiked changed from ${oldWidget.vision.isLiked} to ${widget.vision.isLiked}, likes: ${oldWidget.vision.likes} -> ${widget.vision.likes}');
      _updateStateFromVision();
    }
  }

  void _updateStateFromVision() {
    _isLiked = widget.vision.isLiked;
    _likeCount = widget.vision.likes;
    print('LikeButton: Updated state for vision ${widget.vision.pk} - isLiked: $_isLiked, likeCount: $_likeCount');
  }

  // Method to reset the like state from outside (called by DislikeButton)
  void resetLikeState() {
    if (_isLiked) {
      setState(() {
        _isLiked = false;
        _likeCount = math.max(0, _likeCount - 1);
        print('LikeButton: Reset state due to dislike action - isLiked: $_isLiked, likeCount: $_likeCount');
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  String _formatLikeCount(int count) {
    if (count < 0) return "0"; // Ensure we never show negative counts
    if (count < 1000) return count.toString();
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
    if (count < 1000000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    return '${(count / 1000000000).toStringAsFixed(1)}B';
  }

  // Add this method to verify like state with the server
  Future<void> _verifyLikeState() async {
    if (!mounted) return;
    
    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      final fixed = await visionProvider.verifyLikeDislikeState(widget.vision.pk);
      if (fixed && mounted) {
        print('LikeButton: Like state was fixed for vision ${widget.vision.pk}');
      }
    } catch (e) {
      print('LikeButton: Error verifying like state: $e');
    }
  }

  Future<void> _handleLikePressed() async {
    // Skip if testing or already debouncing
    if (widget.isTesting || _debounceTimer?.isActive == true) {
      print('LikeButton: Skipping like action - isTesting: ${widget.isTesting}, debouncing: ${_debounceTimer?.isActive == true}');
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
    final originalIsLiked = _isLiked;
    final originalLikeCount = _likeCount;

    // IMMEDIATE OPTIMISTIC UPDATE
    // If we're disliked, coordinate with the dislike button before applying our own changes
    if (widget.vision.isDisliked && widget.onDislikeReset != null) {
      // Notify the dislike button to reset its state
      widget.onDislikeReset!();
    }
    
    // Apply optimistic update immediately for responsive UX
    setState(() {
      _isLiked = !_isLiked;
      _likeCount += _isLiked ? 1 : -1;
      if (_likeCount < 0) _likeCount = 0; // Safety check

      // Don't set isProcessing flag - we want the UI to remain interactive
      print('LikeButton: Optimistic UI update - isLiked: $_isLiked, likeCount: $_likeCount');
    });

    // Play animation
    _controller.forward(from: 0.0);

    // Notify parent of state change immediately (for optimistic updates in parent)
    if (widget.onLikeStateChanged != null) {
      widget.onLikeStateChanged!(_isLiked);
      print('LikeButton: Notified parent of optimistic like state change to $_isLiked');
    }

    // Now perform the actual API call in the background
    try {
      final visionProvider = Provider.of<VisionProvider>(context, listen: false);
      print('LikeButton: Calling provider likeOrUnlikeVision for vision ${widget.vision.pk}');
      final result = await visionProvider.likeOrUnlikeVision(widget.vision.pk);
      print('LikeButton: Provider returned result: $result');

      // Only update UI if response doesn't match our optimistic update
      if (result['success'] && mounted && requestId == _currentRequestId) {
        final serverIsLiked = (result['message'] ?? '').contains('liked') && !(result['message'] ?? '').contains('unliked');
        final serverLikeCount = result['likes'] ?? 0;
        
        if (serverIsLiked != _isLiked || serverLikeCount != _likeCount) {
          setState(() {
            _isLiked = serverIsLiked;
            _likeCount = serverLikeCount;
            if (_likeCount < 0) _likeCount = 0; // Safety check
            print('LikeButton: Correcting state from server - isLiked: $_isLiked, likeCount: $_likeCount');
          });
          
          // Only notify parent if our state changed
          if (widget.onLikeStateChanged != null && serverIsLiked != originalIsLiked) {
            widget.onLikeStateChanged!(_isLiked);
          }
        }
      } else if (!result['success'] && mounted && requestId == _currentRequestId) {
        // Revert on failure
        setState(() {
          _isLiked = originalIsLiked;
          _likeCount = originalLikeCount;
          print('LikeButton: Reverting to original state due to failure - isLiked: $_isLiked, likeCount: $_likeCount');
        });
        
        // Notify parent of state change reversion
        if (widget.onLikeStateChanged != null && _isLiked != originalIsLiked) {
          widget.onLikeStateChanged!(originalIsLiked);
        }
        
        if (mounted) {
          // Show a subtle error message that doesn't interrupt the user
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed to update like status'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      print('LikeButton: Error processing like action: $e');
      
      // Only revert if this is still current operation and we're mounted
      if (mounted && requestId == _currentRequestId) {
        setState(() {
          _isLiked = originalIsLiked;
          _likeCount = originalLikeCount;
          print('LikeButton: Reverting to original state due to error - isLiked: $_isLiked, likeCount: $_likeCount');
        });
        
        // Notify parent of state change reversion
        if (widget.onLikeStateChanged != null && _isLiked != originalIsLiked) {
          widget.onLikeStateChanged!(originalIsLiked);
        }
        
        // Show a subtle error message that doesn't interrupt the user
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not update like status'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      // Verify state with server regardless, but with a delay to not interfere with UX
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (mounted) {
          _verifyLikeState();
        } else {
          try {
            final visionProvider = Provider.of<VisionProvider>(context, listen: false);
            visionProvider.verifyLikeDislikeState(widget.vision.pk);
          } catch (e) {
            print('LikeButton: Error verifying state after operation: $e');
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
          _isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
          color: _isLiked ? Theme.of(context).colorScheme.primary : Colors.white,
          size: 26,
        ),
        size: 62,
        text: _formatLikeCount(_likeCount),
        onPressed: _isProcessing ? () {} : () => _handleLikePressed(),
        color: _isLiked ? Theme.of(context).colorScheme.primary.withOpacity(0.35) : null,
        useGradient: true,
        useShadow: false, // Remove excessive shadows
        persistVisibility: true, // Keep this flag to ensure button persists during fade-outs
      ),
    );
  }
}