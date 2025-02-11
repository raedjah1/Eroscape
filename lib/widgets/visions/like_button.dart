import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:provider/provider.dart';
import '../buttons/SquaredIconTextButton.dart';

class LikeButton extends StatefulWidget {
  final Vision vision;
  final Color activeColor;
  final Color defaultColor;
  final bool isTesting;

  const LikeButton({
    super.key,
    required this.vision,
    this.activeColor = Colors.green,
    this.defaultColor = Colors.white,
    this.isTesting = false,
  });

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isLiked = false;
  int _likeCount = 0;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.vision.isLiked;
    _likeCount = widget.vision.likes;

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
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatLikeCount(int count) {
    if (count < 1000) return count.toString();
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
    if (count < 1000000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    return '${(count / 1000000000).toStringAsFixed(1)}B';
  }

  Future<void> _handleLikePressed() async {
    if(widget.isTesting) return;

    // Optimistically update UI
    setState(() {
      _isLiked = !_isLiked;
      _likeCount += _isLiked ? 1 : -1;
    });

    // Play animation
    _controller.forward(from: 0.0);

    try {
      final result = await Provider.of<VisionProvider>(context, listen: false)
          .likeOrDislikeVision(widget.vision.pk);

      if (result['success']) {
        // Update with actual server response
        setState(() {
          _likeCount = result['likes'];
          _isLiked = result['message'] == 'Vision liked';
        });
      } else {
        // Revert on failure
        setState(() {
          _isLiked = !_isLiked;
          _likeCount = widget.vision.likes;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result['message'])),
          );
        }
      }
    } catch (e) {
      if (mounted) {

        // Revert on error
        setState(() {
          _isLiked = !_isLiked;
          _likeCount = widget.vision.likes;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update like status')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: SquareIconTextButton(
        icon: SvgPicture.asset(
          'assets/icons/heart.svg',
          width: 24,
          height: 24,
          colorFilter: ColorFilter.mode(
            _isLiked ? Theme.of(context).primaryColor : Colors.white,
            BlendMode.srcIn,
          ),
        ),
        size: 60,
        text: _formatLikeCount(_likeCount),
        onPressed: _handleLikePressed,
        color: _isLiked ? Theme.of(context).primaryColor.withOpacity(0.2) : null,
      ),
    );
  }
}