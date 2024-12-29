import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/widgets/comments/CommentModal.dart';
import 'package:provider/provider.dart';

/// A widget that displays action buttons for a vision (like, share, comment, etc.)
class VisionActionButtons extends StatefulWidget {
  final Vision vision;
  final VoidCallback onInfoPressed;
  final VoidCallback onSharePressed;
  final VoidCallback onPollPressed;
  final VoidCallback onVRPressed;

  const VisionActionButtons({
    super.key,
    required this.vision,
    required this.onInfoPressed,
    required this.onSharePressed,
    required this.onPollPressed,
    required this.onVRPressed,
  });

  @override
  State<VisionActionButtons> createState() => _VisionActionButtonsState();
}

class _VisionActionButtonsState extends State<VisionActionButtons> {
  bool _isLiked = false;

  void _handleLike() async {
    final visionProvider = Provider.of<VisionProvider>(context, listen: false);
    final result = await visionProvider.likeOrDislikeVision(widget.vision.pk);
    
    if (!result.containsKey('error')) {
      setState(() {
        _isLiked = !_isLiked;
      });
    }
  }

  void _showComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentModal(visionId: widget.vision.pk),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SquareIconTextButton(
          icon: SvgPicture.asset('assets/icons/poll.svg', color: Colors.white),
          text: 'Poll',
          onPressed: widget.onPollPressed,
          size: 60,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 16),
        SquareIconTextButton(
          icon: SvgPicture.asset(
            'assets/icons/heart.svg',
            color: _isLiked ? primaryColor : Colors.white,
          ),
          text: '${widget.vision.likes}',
          onPressed: _handleLike,
          size: 60,
          textColor: _isLiked ? primaryColor : Colors.white,
        ),
        const SizedBox(height: 16),
        SquareIconTextButton(
          icon: SvgPicture.asset('assets/icons/comment.svg', color: Colors.white),
          text: '${widget.vision.comments}',
          onPressed: _showComments,
          size: 60,
        ),
        const SizedBox(height: 16),
        if (widget.vision.aspectRatio == 'VR180' || widget.vision.aspectRatio == 'VR360')
          SquareIconTextButton(
            icon: SvgPicture.asset('assets/icons/vr_headset.svg', color: Colors.white),
            text: 'VR',
            onPressed: widget.onVRPressed,
            size: 60,
          ),
      ],
    );
  }
} 