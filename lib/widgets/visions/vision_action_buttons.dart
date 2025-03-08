import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/visions/like_button.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/VisionProvider.dart';
import 'package:pov/providers/PaymentsProvider.dart';
import 'package:pov/widgets/bottomsheets/tip_bottomsheet.dart';
import 'package:pov/widgets/chat/chat_modal.dart';
import 'package:pov/widgets/comments/CommentModal.dart';
import 'package:pov/services/live_chat_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/widgets/buttons/SquaredIconTextButton.dart';
import 'package:pov/providers/CommentProvider.dart';

class VisionActionButtons extends StatelessWidget {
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
  });

  Future<void> _handleDoubleTapLike(BuildContext context) async {
    if(isTesting) return;

    if (!vision.isLiked) {
      await Provider.of<VisionProvider>(context, listen: false)
          .likeOrDislikeVision(vision.pk);
    }
  }

  void _showTipBottomSheet(BuildContext context) {
    if(isTesting) return;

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
    print('isTesting: $isTesting');
    if(isTesting) return;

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
        child: vision.live 
          ? ChatModal(
              vision: vision,
              onTipPressed: () => _showTipBottomSheet(context),
            )
          : CommentModal(
              visionId: vision.pk,
              onTipPressed: () => _showTipBottomSheet(context),
            ),
      ),
    );
  }

  Future<void> _handleSendTip(BuildContext context, String message, double amount) async {
    try {
      if (vision.creator == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Creator not found')),
        );
        return;
      }

      final paymentsProvider = Provider.of<PaymentsProvider>(context, listen: false);
      var tip = await paymentsProvider.sendTip(
        amount: amount.toInt(),
        creatorId: vision.creator!.pk,
        visionId: vision.pk,
        commentText: message,
      );

      // Get user info for chat message
      final userId = tip.user.pk;
      final username = tip.user.username;
      final profilePicUrl = tip.user.profilePicUrl;
      final isVerified = tip.user.isVerified;

      debugPrint('Vision Creator: ${vision.creator?.pk}');
      debugPrint('User ID: $userId');
      debugPrint('Username: $username');
      debugPrint('Profile Pic URL: $profilePicUrl');
      debugPrint('Is Verified: $isVerified');

      // Initialize chat service and send tip message
      final chatService = LiveChatService();
      chatService.initializeChat(vision);
      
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
    return SizedBox(
      width: MediaQuery.of(context).size.width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left side buttons (Info, Share, VR)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Info Button
                SquareIconTextButton(
                  icon: const Icon(Icons.info_outline, color: Colors.white, size: 24),
                  text: 'Info',
                  onPressed: onInfoPressed,
                  size: 60,
                ),
                const SizedBox(height: 16),

                // Share Button
                SquareIconTextButton(
                  icon: const Icon(Icons.share, color: Colors.white, size: 24),
                  text: 'Share',
                  onPressed: onSharePressed,
                  size: 60,
                ),
                const SizedBox(height: 16),

                // VR Button (if VR content)
                if (vision.aspectRatio == 'VR180' || vision.aspectRatio == 'VR360')
                  Column(
                    children: [
                      SquareIconTextButton(
                        icon: SvgPicture.asset(
                          'assets/icons/vr_headset.svg',
                          width: 24,
                          height: 24,
                          colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                        ),
                        text: 'VR',
                        onPressed: onVRPressed,
                        size: 60,
                      ),
                      const SizedBox(height: 16),
                      // Recenter Button
                      if (onRecenterPressed != null)
                        SquareIconTextButton(
                          icon: const Icon(Icons.center_focus_strong, color: Colors.white, size: 24),
                          text: 'Recenter',
                          onPressed: onRecenterPressed!,
                          size: 60,
                        ),
                      if (onGyroscopeToggle != null)
                        Column(
                          children: [
                            const SizedBox(height: 16),
                            SquareIconTextButton(
                              icon: Icon(
                                isGyroscopeEnabled == true 
                                  ? Icons.screen_rotation 
                                  : Icons.screen_rotation_outlined,
                                color: Colors.white,
                                size: 24,
                              ),
                              text: isGyroscopeEnabled == true ? 'Gyro On' : 'Gyro Off',
                              onPressed: onGyroscopeToggle!,
                              size: 60,
                              color: isGyroscopeEnabled == true 
                                ? Theme.of(context).primaryColor.withOpacity(0.2)
                                : null,
                            ),
                          ],
                        ),
                    ],
                  ),
              ],
            ),

            // Right side buttons (Like, Chat/Comments, Tip, Poll)
            GestureDetector(
              onDoubleTap: () => _handleDoubleTapLike(context),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Like Button
                  LikeButton(vision: vision, isTesting: isTesting),
                  const SizedBox(height: 16),

                  // Chat/Comments Button
                  SquareIconTextButton(
                    icon: SvgPicture.asset(
                      'assets/icons/comment.svg',
                      width: 24,
                      height: 24,
                      colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                    ),
                    text: vision.live ? 'Chat' : _formatCount(vision.commentCount),
                    onPressed: () {
                      if (vision.live && onChatToggle != null) {
                        onChatToggle!();
                      } else {
                        _showCommentModal(context);
                      }
                    },
                    size: 60,
                    color: vision.live && (isChatOverlayActive ?? false)
                        ? Theme.of(context).primaryColor.withOpacity(0.2)
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // Tip Button
                  SquareIconTextButton(
                    icon: const Icon(Icons.monetization_on_outlined, color: Colors.white, size: 24),
                    text: 'Tip',
                    onPressed: () => _showTipBottomSheet(context),
                    size: 60,
                  ),
                  const SizedBox(height: 16),
                  // Poll Button (if available)
                  // if (vision.live)
                  //   Column(
                  //     children: [
                  //       SquareIconTextButton(
                  //         icon: const Icon(Icons.poll, color: Colors.white, size: 24),
                  //         text: 'Poll',
                  //         onPressed: onPollPressed,
                  //         size: 60,
                  //       ),
                  //       const SizedBox(height: 16),
                  //     ],
                  //   ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
} 