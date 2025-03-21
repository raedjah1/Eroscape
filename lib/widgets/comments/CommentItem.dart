import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/providers/CommentProvider.dart';
import 'package:pov/widgets/comments/CommentRepliesModal.dart';
import 'package:pov/utils/app_strings.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:readmore/readmore.dart';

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
  final TextEditingController _editController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _editController.text = widget.comment.text;
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CommentItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If a new reply was added, show the replies
    if (widget.comment.repliesCount > oldWidget.comment.repliesCount) {
      setState(() {
        _showReplies = true;
      });
    }
    // Update edit controller if comment text changed
    if (widget.comment.text != oldWidget.comment.text) {
      _editController.text = widget.comment.text;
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

  void _showOptionsMenu(BuildContext context) {
    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
    final isCurrentUser = widget.comment.user.username == commentProvider.commentService.apiService.username;

    if (!isCurrentUser) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit),
                title: Text(AppStrings.editComment),
                onTap: () {
                  Navigator.pop(context);
                  _showEditDialog(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: Text(AppStrings.deleteComment, style: const TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _showDeleteConfirmation(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(AppStrings.editComment),
          content: TextField(
            controller: _editController,
            decoration: InputDecoration(
              hintText: AppStrings.editCommentHint,
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppStrings.cancel),
            ),
            TextButton(
              onPressed: () async {
                final commentProvider = Provider.of<CommentProvider>(context, listen: false);
                final success = await commentProvider.editComment(widget.comment, _editController.text);
                
                Navigator.pop(context);
                
                if (!success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppStrings.failedToEditComment),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: Text(AppStrings.save),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(AppStrings.deleteComment),
          content: Text(AppStrings.deleteCommentConfirmation),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppStrings.cancel),
            ),
            TextButton(
              onPressed: () {
                final commentProvider = Provider.of<CommentProvider>(context, listen: false);
                commentProvider.deleteComment(widget.comment);
                Navigator.pop(context);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text(AppStrings.delete),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
    final isCurrentUser = widget.comment.user.username == commentProvider.commentService.apiService.username;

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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () async {
                  // Navigate to creator profile when profile picture is clicked
                  final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
                  
                  // Show loading indicator
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Loading creator profile...'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                  
                  try {
                    // Search for the creator by username
                    final creators = await profileProvider.searchCreators(widget.comment.user.username);
                    
                    if (creators.isNotEmpty) {
                      // Find the creator that matches the user ID
                      final creator = creators.firstWhere(
                        (c) => c.username == widget.comment.user.username,
                        orElse: () => Creator(
                          pk: widget.comment.user.pk,
                          username: widget.comment.user.username,
                          profilePicUrl: widget.comment.user.profilePicUrl,
                          isVerified: widget.comment.user.isVerified,
                          subscriptionPrice: 0.0,
                          subscribers: 0,
                        ),
                      );
                      
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CreatorProfileScreen(
                            creator: creator,
                          ),
                        ),
                      );
                    } else {
                      // If no creator found, use the basic info we have
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CreatorProfileScreen(
                            creator: Creator(
                              pk: widget.comment.user.pk,
                              username: widget.comment.user.username,
                              profilePicUrl: widget.comment.user.profilePicUrl,
                              isVerified: widget.comment.user.isVerified,
                              subscriptionPrice: 0.0,
                              subscribers: 0,
                            ),
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    // If there's an error, use the basic info we have
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CreatorProfileScreen(
                          creator: Creator(
                            pk: widget.comment.user.pk,
                            username: widget.comment.user.username,
                            profilePicUrl: widget.comment.user.profilePicUrl,
                            isVerified: widget.comment.user.isVerified,
                            subscriptionPrice: 0.0,
                            subscribers: 0,
                          ),
                        ),
                      ),
                    );
                  }
                },
                child: CircleAvatar(
                  radius: 16,
                  backgroundImage: CachedNetworkImageProvider(widget.comment.user.profilePicUrl ?? ''),
                  backgroundColor: Colors.grey.withOpacity(0.1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () async {
                            // Navigate to creator profile when username is clicked
                            final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
                            
                            // Show loading indicator
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Loading creator profile...'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                            
                            try {
                              // Search for the creator by username
                              final creators = await profileProvider.searchCreators(widget.comment.user.username);
                              
                              if (creators.isNotEmpty) {
                                // Find the creator that matches the user ID
                                final creator = creators.firstWhere(
                                  (c) => c.username == widget.comment.user.username,
                                  orElse: () => Creator(
                                    pk: widget.comment.user.pk,
                                    username: widget.comment.user.username,
                                    profilePicUrl: widget.comment.user.profilePicUrl,
                                    isVerified: widget.comment.user.isVerified,
                                    subscriptionPrice: 0.0,
                                    subscribers: 0,
                                  ),
                                );
                                
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CreatorProfileScreen(
                                      creator: creator,
                                    ),
                                  ),
                                );
                              } else {
                                // If no creator found, use the basic info we have
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CreatorProfileScreen(
                                      creator: Creator(
                                        pk: widget.comment.user.pk,
                                        username: widget.comment.user.username,
                                        profilePicUrl: widget.comment.user.profilePicUrl,
                                        isVerified: widget.comment.user.isVerified,
                                        subscriptionPrice: 0.0,
                                        subscribers: 0,
                                      ),
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              // If there's an error, use the basic info we have
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CreatorProfileScreen(
                                    creator: Creator(
                                      pk: widget.comment.user.pk,
                                      username: widget.comment.user.username,
                                      profilePicUrl: widget.comment.user.profilePicUrl,
                                      isVerified: widget.comment.user.isVerified,
                                      subscriptionPrice: 0.0,
                                      subscribers: 0,
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                          child: Text(
                            widget.comment.user.username,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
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
                      child: ReadMoreText(
                        widget.comment.text,
                        trimLines: 3,
                        colorClickableText: Theme.of(context).primaryColor,
                        trimMode: TrimMode.Line,
                        trimCollapsedText: 'see more',
                        trimExpandedText: 'see less',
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
                        moreStyle: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          fontFamily: 'GilroyRegular',
                        ),
                        lessStyle: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          fontFamily: 'GilroyRegular',
                        ),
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
              SizedBox(
                width: 48, // Fixed width for the interaction column
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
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
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(),
                      visualDensity: VisualDensity.compact,
                    ),
                    Text(
                      widget.comment.likesCount.toString(),
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                    if (isCurrentUser)
                      IconButton(
                        icon: const Icon(
                          Icons.more_vert,
                          color: Colors.white54,
                          size: 20,
                        ),
                        onPressed: () => _showOptionsMenu(context),
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
} 