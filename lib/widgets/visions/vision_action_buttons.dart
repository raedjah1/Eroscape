import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/visions/like_button.dart';
import 'package:pov/widgets/visions/dislike_button.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/widgets/bottomsheets/tip_bottomsheet.dart';
import 'package:pov/widgets/chat/chat_modal.dart';
import 'package:pov/widgets/comments/CommentModal.dart';
import 'package:pov/services/live_chat_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/widgets/buttons/SquareIconTextButton.dart';
import 'package:pov/providers/CommentProvider.dart';

class VisionActionButtons extends StatefulWidget {
  final Vision vision;
  final VoidCallback onInfoPressed;
  final VoidCallback onSharePressed;
  final VoidCallback onPollPressed;
  final VoidCallback onVRPressed;
  final VoidCallback? onRecenterPressed;
  final VoidCallback? onGyroscopeToggle;
  final bool? isGyroscopeEnabled;
  final bool isTesting;
  final VoidCallback? onChatToggle;
  final bool? isChatOverlayActive;
  final VoidCallback? onPauseVideo;

  const VisionActionButtons({
    super.key,
    required this.vision,
    required this.onInfoPressed,
    required this.onSharePressed,
    required this.onPollPressed,
    required this.onVRPressed,
    this.onRecenterPressed,
    this.onGyroscopeToggle,
    this.isGyroscopeEnabled,
    required this.isTesting,
    this.onChatToggle,
    this.isChatOverlayActive,
    this.onPauseVideo,
  });

  @override
  State<VisionActionButtons> createState() => _VisionActionButtonsState();
}

class _VisionActionButtonsState extends State<VisionActionButtons> {
  late Vision _currentVision;
  
  // Add references to the button states for coordination, using the public classes
  final GlobalKey<LikeButtonState> _likeButtonKey = GlobalKey<LikeButtonState>();
  final GlobalKey<DislikeButtonState> _dislikeButtonKey = GlobalKey<DislikeButtonState>();
  
  @override
  void initState() {
    super.initState();
    _currentVision = widget.vision;
  }
  
  @override
  void didUpdateWidget(VisionActionButtons oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.vision.pk != widget.vision.pk) {
      _currentVision = widget.vision;
    }
  }

  Future<void> _handleDoubleTapLike(BuildContext context) async {
    if(widget.isTesting) return;

    if (!_currentVision.isLiked) {
      await Provider.of<VisionProvider>(context, listen: false)
          .likeOrUnlikeVision(_currentVision.pk);
    }
  }

  void _handleLikeStateChanged(bool isLiked) {
    // If liked, ensure not disliked in local state
    if (isLiked && _currentVision.isDisliked) {
      setState(() {
        _currentVision = Vision(
          pk: _currentVision.pk,
          title: _currentVision.title,
          thumbnail: _currentVision.thumbnail,
          creator: _currentVision.creator,
          views: _currentVision.views,
          url: _currentVision.url,
          likes: _currentVision.likes,
          dislikes: _currentVision.dislikes,
          live: _currentVision.live,
          aspectRatio: _currentVision.aspectRatio,
          stereoMapping: _currentVision.stereoMapping,
          description: _currentVision.description,
          status: _currentVision.status,
          isLocked: _currentVision.isLocked,
          isLiked: isLiked,
          isDisliked: false, // Reset disliked state
          createdAt: _currentVision.createdAt,
          isInteractive: _currentVision.isInteractive,
          isHighlight: _currentVision.isHighlight,
          storyNodes: _currentVision.storyNodes,
          interests: _currentVision.interests,
          watchedAt: _currentVision.watchedAt,
          commentCount: _currentVision.commentCount,
          cameraType: _currentVision.cameraType,
          quality: _currentVision.quality,
          accessType: _currentVision.accessType,
          ppvPrice: _currentVision.ppvPrice,
          tipsReceived: _currentVision.tipsReceived,
          tipCount: _currentVision.tipCount,
          duration: _currentVision.duration,
        );
      });
    }
  }

  void _handleDislikeStateChanged(bool isDisliked) {
    // If disliked, ensure not liked in local state
    if (isDisliked && _currentVision.isLiked) {
      setState(() {
        _currentVision = Vision(
          pk: _currentVision.pk,
          title: _currentVision.title,
          thumbnail: _currentVision.thumbnail,
          creator: _currentVision.creator,
          views: _currentVision.views,
          url: _currentVision.url,
          likes: _currentVision.likes,
          dislikes: _currentVision.dislikes,
          live: _currentVision.live,
          aspectRatio: _currentVision.aspectRatio,
          stereoMapping: _currentVision.stereoMapping,
          description: _currentVision.description,
          status: _currentVision.status,
          isLocked: _currentVision.isLocked,
          isLiked: false, // Reset liked state
          isDisliked: isDisliked,
          createdAt: _currentVision.createdAt,
          isInteractive: _currentVision.isInteractive,
          isHighlight: _currentVision.isHighlight,
          storyNodes: _currentVision.storyNodes,
          interests: _currentVision.interests,
          watchedAt: _currentVision.watchedAt,
          commentCount: _currentVision.commentCount,
          cameraType: _currentVision.cameraType,
          quality: _currentVision.quality,
          accessType: _currentVision.accessType,
          ppvPrice: _currentVision.ppvPrice,
          tipsReceived: _currentVision.tipsReceived,
          tipCount: _currentVision.tipCount,
          duration: _currentVision.duration,
        );
      });
    }
  }

  // Reset like button state when the dislike button is clicked
  void _resetLikeState() {
    _likeButtonKey.currentState?.resetLikeState();
  }

  // Reset dislike button state when the like button is clicked
  void _resetDislikeState() {
    _dislikeButtonKey.currentState?.resetDislikeState();
  }

  void _showTipBottomSheet(BuildContext context) {
    if(widget.isTesting) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: TipBottomSheet(
          onSendTip: (message, amount) async {
            await _handleSendTip(context, message, amount.toDouble());
          },
        ),
      ),
    );
  }

  void _showCommentModal(BuildContext context) {
    print('isTesting: ${widget.isTesting}');
    if(widget.isTesting) return;

    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
    // Clear existing comments before showing modal
    commentProvider.comments.clear();
    commentProvider.replies.clear();
    commentProvider.nextPageUrl = null;
    commentProvider.totalComments = 0;
    commentProvider.loadingComments = true;
    commentProvider.notifyListeners();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _currentVision.live 
          ? ChatModal(
              vision: _currentVision,
              onTipPressed: () => _showTipBottomSheet(context),
            )
          : CommentModal(
              visionId: _currentVision.pk,
              onTipPressed: () => _showTipBottomSheet(context),
              onNavigateToProfile: widget.onPauseVideo,
            ),
      ),
    );
  }

  Future<void> _handleSendTip(BuildContext context, String message, double amount) async {
    try {
      if (_currentVision.creator == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Creator not found')),
        );
        return;
      }

      final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
      var tip = await paymentsProvider.sendTip(
        amount: amount.toInt(),
        creatorId: _currentVision.creator!.pk,
        visionId: _currentVision.pk,
        commentText: message,
      );

      // Get user info for chat message
      final userId = tip.user.pk;
      final username = tip.user.username;
      final profilePicUrl = tip.user.profilePicUrl;
      final isVerified = tip.user.isVerified;

      debugPrint('Vision Creator: ${_currentVision.creator?.pk}');
      debugPrint('User ID: $userId');
      debugPrint('Username: $username');
      debugPrint('Profile Pic URL: $profilePicUrl');
      debugPrint('Is Verified: $isVerified');

      // Initialize chat service and send tip message
      final chatService = LiveChatService();
      chatService.initializeChat(_currentVision);
      
      chatService.sendTipMessage(
        userId: userId,
        username: username,
        message: message,
        profilePicUrl: profilePicUrl,
        isVerified: isVerified,
        amount: amount.toDouble(),
      );

      debugPrint('Tip message sent to chat: $message, amount: $amount');
      chatService.dispose();
    
      if (context.mounted) {
        debugPrint('VisionActionButtons: Tip sent successfully, calling Navigator.pop(context)');
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tip sent successfully!')),
        );
      }
    } catch (e) {
      debugPrint('VisionActionButtons: Error sending tip: $e');
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send tip: ${e.toString()}')),
        );
      }
    }
  }

  String _formatCount(int count) {
    if (count < 1000) return count.toString();
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
    if (count < 1000000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    return '${(count / 1000000000).toStringAsFixed(1)}B';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isVRContent = _currentVision.aspectRatio == 'VR180' || _currentVision.aspectRatio == 'VR360';
    
    return SizedBox(
      width: MediaQuery.of(context).size.width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left side buttons (Info, Share, VR, Tip)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Info Button
                SquareIconTextButton(
                  icon: const Icon(Icons.info_outline, color: Colors.white, size: 24),
                  text: 'Info',
                  onPressed: widget.onInfoPressed,
                  size: 60,
                  useGradient: true,
                ),
                const SizedBox(height: 16),

                // Share Button
                SquareIconTextButton(
                  icon: const Icon(Icons.share, color: Colors.white, size: 24),
                  text: 'Share',
                  onPressed: widget.onSharePressed,
                  size: 60,
                  useGradient: true,
                ),
                const SizedBox(height: 16),

                // VR Button (if VR content)
                if (isVRContent)
                  SquareIconTextButton(
                    icon: SvgPicture.asset(
                      'assets/icons/vr_headset.svg',
                      width: 24,
                      height: 24,
                      colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                    ),
                    text: 'VR',
                    onPressed: widget.onVRPressed,
                    size: 60,
                    useGradient: true,
                  ),
                if (isVRContent)
                  const SizedBox(height: 16),

                // Tip Button (moved from right side)
                SquareIconTextButton(
                  icon: const Icon(Icons.monetization_on_outlined, color: Colors.white, size: 24),
                  text: 'Tip',
                  onPressed: () => _showTipBottomSheet(context),
                  size: 60,
                  useGradient: true,
                  color: theme.colorScheme.secondary.withOpacity(0.2),
                ),
              ],
            ),

            // Right side buttons with Like and Dislike in a more prominent position
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Like & Dislike Container - These will remain visible when UI fades
                // This special container ensures these buttons stay visible
                Container(
                  // Simpler container with minimal styling
                  // The persistVisibility flag in SquareIconTextButton handles the fade-out behavior
                  child: GestureDetector(
                    onDoubleTap: () => _handleDoubleTapLike(context),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Like Button - Will persist during fade-outs
                        LikeButton(
                          key: _likeButtonKey,
                          vision: _currentVision, 
                          isTesting: widget.isTesting,
                          onLikeStateChanged: _handleLikeStateChanged,
                          onDislikeReset: _resetDislikeState,
                        ),
                        const SizedBox(height: 16),
                        
                        // Dislike Button - Will persist during fade-outs
                        DislikeButton(
                          key: _dislikeButtonKey,
                          vision: _currentVision, 
                          isTesting: widget.isTesting,
                          onDislikeStateChanged: _handleDislikeStateChanged,
                          onLikeReset: _resetLikeState,
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Other Action Buttons - These can fade out
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Chat/Comments Button
                    SquareIconTextButton(
                      icon: SvgPicture.asset(
                        'assets/icons/comment.svg',
                        width: 24,
                        height: 24,
                        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                      ),
                      text: _currentVision.live ? 'Chat' : _formatCount(_currentVision.commentCount),
                      onPressed: () {
                        if (_currentVision.live && widget.onChatToggle != null) {
                          widget.onChatToggle!();
                        } else {
                          _showCommentModal(context);
                        }
                      },
                      size: 60,
                      useGradient: true,
                      color: _currentVision.live && (widget.isChatOverlayActive ?? false)
                          ? theme.colorScheme.primary.withOpacity(0.4)
                          : null,
                    ),
                    const SizedBox(height: 16),

                    // Recenter Button (moved from left side)
                    if (isVRContent && widget.onRecenterPressed != null)
                      SquareIconTextButton(
                        icon: const Icon(Icons.center_focus_strong, color: Colors.white, size: 24),
                        text: 'Recenter',
                        onPressed: widget.onRecenterPressed!,
                        size: 60,
                        useGradient: true,
                        color: theme.colorScheme.tertiary.withOpacity(0.3),
                      ),
                    if (isVRContent && widget.onRecenterPressed != null)
                      const SizedBox(height: 16),
                    
                    // Gyroscope Toggle (moved from left side)
                    if (isVRContent && widget.onGyroscopeToggle != null)
                      SquareIconTextButton(
                        icon: Icon(
                          widget.isGyroscopeEnabled == true 
                            ? Icons.screen_rotation 
                            : Icons.screen_rotation_outlined,
                          color: Colors.white,
                          size: 24,
                        ),
                        text: widget.isGyroscopeEnabled == true ? 'Gyro On' : 'Gyro Off',
                        onPressed: widget.onGyroscopeToggle!,
                        size: 60,
                        useGradient: true,
                        color: widget.isGyroscopeEnabled == true 
                          ? theme.colorScheme.primary.withOpacity(0.4)
                          : null,
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
} 