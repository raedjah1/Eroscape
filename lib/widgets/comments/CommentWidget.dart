import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/comment.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;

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
  @override
  Widget build(BuildContext context) {
    final commentProvider = context.read<CommentProvider>();
    final spectator = commentProvider.commentService.apiService.spectator;
    bool liked = spectator?.likedComments.contains(widget.comment.pk!) ?? false;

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
                          (widget.comment.user.username ==
                              commentProvider.commentService
                                  .apiService.username)
                              ? GestureDetector(
                            onTap: () async {
                              await value.deleteComment(widget.comment);
                            },
                            child: const Text(
                              'Delete',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.red,
                              ),
                            ),
                          )
                              : Container(),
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
