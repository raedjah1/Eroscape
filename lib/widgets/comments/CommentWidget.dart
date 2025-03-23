import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/comment.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:pov/utils/app_strings.dart';

import '../../providers/CommentProvider.dart';


typedef CommentReplyCallback = void Function(bool replying, Comment comment);

class CommentWidget extends StatefulWidget {
  final Comment comment;
  final double width;
  final CommentReplyCallback callback;

  const CommentWidget({
    super.key,
    required this.comment,
    this.width = 250,
    required this.callback,
  });

  @override
  State<CommentWidget> createState() => _CommentWidgetState();
}

class _CommentWidgetState extends State<CommentWidget> {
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
  void didUpdateWidget(CommentWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.comment.text != oldWidget.comment.text) {
      _editController.text = widget.comment.text;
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
    final commentProvider = context.read<CommentProvider>();
    final spectator = commentProvider.commentService.apiService.spectator;
    bool liked = spectator?.likedComments.contains(widget.comment.pk!) ?? false;
    final isCurrentUser = widget.comment.user.username == commentProvider.commentService.apiService.username;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Consumer<CommentProvider>(
        builder: (context, value, child) {
          return Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 30),
                    child: CircleAvatar(
                      radius: 25,
                      backgroundImage:
                      CachedNetworkImageProvider(widget.comment.user.profilePicUrl),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            widget.comment.user.username,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '| ${timeago.format(widget.comment.createdAt)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: widget.width,
                        child: Text(
                          widget.comment.text,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white,
                            fontFamilyFallback: [
                              'Apple Color Emoji', 
                              'Segoe UI Emoji', 
                              'Noto Color Emoji', 
                              'Android Emoji', 
                              'EmojiSymbols'
                            ],
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 3,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () async {
                              await value.likeOrDislikeComment(widget.comment);
                            },
                            child: Text(
                              liked ? 'Unlike' : 'Like',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.blue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          if (isCurrentUser)
                            GestureDetector(
                              onTap: () => _showOptionsMenu(context),
                              child: Text(
                                'Options',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 15),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () async {
                            await value.likeOrDislikeComment(widget.comment);
                          },
                          child: Icon(
                            liked
                                ? Icons.favorite
                                : Icons.favorite_border_outlined,
                            color: liked ? Colors.red : Colors.white.withOpacity(0.55),
                            size: 15,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${widget.comment.likesCount}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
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
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              value.loadingReplies && value.beingLoaded == widget.comment.pk
                  ? const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF9ccc65),
                  backgroundColor: Colors.white,
                ),
              )
                  : value.errorLoadingReplies
                  ? const Center(
                child: Text(
                  'There was an error! Please try again!',
                  style: TextStyle(color: Colors.white),
                ),
              )
                  : Container(),
            ],
          );
        },
      ),
    );
  }
}
