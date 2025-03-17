import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/providers/CommentProvider.dart';
import 'package:pov/widgets/comments/CommentRepliesModal.dart';

class CommentItem extends StatefulWidget {
  final Comment comment;
  final VoidCallback? onReply;
  final bool isReply;
  final GlobalKey? itemKey;
  final VoidCallback? onTipPressed;

  const CommentItem({
    super.key,
    required this.comment,
    this.onReply,
    this.isReply = false,
    this.itemKey,
    this.onTipPressed,
  });

  @override
  State<CommentItem> createState() => _CommentItemState();
}

class _CommentItemState extends State<CommentItem> {
  bool _showReplies = false;

  @override
  void didUpdateWidget(CommentItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If a new reply was added, show the replies
    if (widget.comment.repliesCount > oldWidget.comment.repliesCount) {
      setState(() {
        _showReplies = true;
      });
    }
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: widget.itemKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: EdgeInsets.only(
            top: 4,
            bottom: 4,
            right: 8,
            left: widget.isReply ? 32 : 8,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundImage: CachedNetworkImageProvider(widget.comment.user.profilePicUrl ?? ''),
                backgroundColor: Colors.grey.withOpacity(0.1),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.comment.user.username,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (widget.comment.user.isVerified)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.verified,
                              size: 14,
                              color: Color(0xFF9ccc65),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            _getTimeAgo(widget.comment.createdAt),
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        widget.comment.text,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontFamily: 'GilroyRegular',
                          height: 1.3,
                          fontFamilyFallback: [
                            'Apple Color Emoji', 
                            'Segoe UI Emoji', 
                            'Noto Color Emoji', 
                            'Android Emoji', 
                            'EmojiSymbols'
                          ],
                        ),
                        textWidthBasis: TextWidthBasis.longestLine,
                      ),
                    ),
                    if (!widget.isReply)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: widget.onReply,
                              child: const Text(
                                'Reply',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            if (widget.comment.repliesCount > 0)
                              Padding(
                                padding: const EdgeInsets.only(left: 16),
                                child: GestureDetector(
                                  onTap: () {
                                    // Clear any cached replies before showing the modal
                                    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
                                    commentProvider.paginatedReplies[widget.comment.pk!] = [];
                                    commentProvider.loadingPaginatedReplies[widget.comment.pk!] = true;
                                    commentProvider.errorLoadingPaginatedReplies[widget.comment.pk!] = false;
                                    commentProvider.nextPageUrlReplies[widget.comment.pk!] = null;
                                    
                                    // Show CommentRepliesModal
                                    showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      useSafeArea: true,
                                      builder: (context) => Padding(
                                        padding: EdgeInsets.only(
                                          bottom: MediaQuery.of(context).viewInsets.bottom,
                                        ),
                                        child: CommentRepliesModal(
                                          parentComment: widget.comment,
                                          onTipPressed: widget.onTipPressed,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.comment,
                                        size: 14,
                                        color: Theme.of(context).primaryColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'View ${widget.comment.repliesCount} ${widget.comment.repliesCount == 1 ? 'reply' : 'replies'}',
                                        style: TextStyle(
                                          color: Theme.of(context).primaryColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    icon: Icon(
                      widget.comment.isLiked ? Icons.favorite : Icons.favorite_border,
                      color: widget.comment.isLiked ? const Color(0xFF9ccc65) : Colors.white54,
                      size: 20,
                    ),
                    onPressed: () {
                      final commentProvider = Provider.of<CommentProvider>(context, listen: false);
                      commentProvider.likeOrDislikeComment(widget.comment);
                    },
                  ),
                  Text(
                    widget.comment.likesCount.toString(),
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
} 