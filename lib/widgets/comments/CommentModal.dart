// The CommentModal widget is used to display and manage comments for a specific vision. It fetches comments, displays them, allows users to post new comments, and handles errors and loading states. The widget interacts with the APIIntegrationService to perform these actions.
//
// Key Features
// Fetches and displays comments for a given vision.
// Allows users to post new comments.
// Displays loading and error states.
// Updates the comment list dynamically.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/models/user.dart';
import 'package:pov/providers/CommentProvider.dart';
import 'package:pov/widgets/comments/CommentItem.dart';
import 'package:pov/utils/text_styles.dart';
import 'package:pov/widgets/detector/delayed_gesture_detector.dart';

class CommentModal extends StatefulWidget {
  final int visionId;
  final VoidCallback? onTipPressed;

  const CommentModal({
    Key? key,
    required this.visionId,
    this.onTipPressed,
  }) : super(key: key);

  @override
  _CommentModalState createState() => _CommentModalState();
}

class _CommentModalState extends State<CommentModal> {
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isComposing = false;
  Comment? _replyingTo;
  Comment? _pendingComment;
  bool _isPostingComment = false;
  final GlobalKey _newCommentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadComments();
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(CommentModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visionId != oldWidget.visionId) {
      // Reset state
      setState(() {
        _replyingTo = null;
        _pendingComment = null;
        _isPostingComment = false;
        _commentController.clear();
        _isComposing = false;
      });
      // Load new comments
      _loadComments();
    }
  }

  void _loadComments() {
    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
    commentProvider.getComments(widget.visionId);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      final commentProvider = Provider.of<CommentProvider>(context, listen: false);
      commentProvider.loadMoreComments(widget.visionId);
    }
  }

  Future<void> _scrollToComment(GlobalKey key) async {
    // Wait for the widget to be built
    await Future.delayed(const Duration(milliseconds: 100));
    
    if (!mounted) return;
    
    final context = key.currentContext;
    if (context != null) {
      await Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: 1,
      );
    }
  }

  Future<void> _handleSubmitted(String text) async {
    if (text.isEmpty) return;

    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
    
    setState(() {
      _isPostingComment = true;
      _commentController.clear();
      _isComposing = false;
    });

    try {
      if (_replyingTo != null) {
        await commentProvider.postReply(_replyingTo!.pk!, text);
        setState(() => _replyingTo = null);
        // For replies, scroll to the specific comment
        await _scrollToComment(_newCommentKey);
      } else {
        await commentProvider.postComment(widget.visionId, text);
        // For new comments, scroll to top with padding
        if (_scrollController.hasClients) {
          await _scrollController.animateTo(
            _scrollController.position.minScrollExtent - 20, // Extra 20 pixels of padding
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to post comment: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPostingComment = false;
          _pendingComment = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF343434),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 20),
            child: Text(
              'Comments',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 17,
                color: Colors.white,
              ),
            ),
          ),

          // Comments List
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.4,
            child: Consumer<CommentProvider>(
              builder: (context, commentProvider, child) {
                if (commentProvider.loadingComments && commentProvider.comments.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF9ccc65),
                      backgroundColor: Colors.white,
                    ),
                  );
                }

                if (commentProvider.errorLoadingComments && commentProvider.comments.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Failed to load comments',
                          style: TextStyle(color: Colors.white54),
                        ),
                        TextButton(
                          onPressed: _loadComments,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                final allComments = [...commentProvider.comments];
                if (_isPostingComment) {
                  final apiService = commentProvider.commentService.apiService;
                  int? userId;
                  try {
                    userId = int.parse(apiService.id);
                  } catch (e) {
                    userId = -1;
                  }
                  allComments.insert(0, Comment(
                    pk: -1,
                    user: User(
                      pk: userId,
                      username: apiService.username,
                      token: apiService.token,
                      profilePicUrl: apiService.profilePicUrl,
                      signInMethod: 'email',
                      isVerified: false,
                    ),
                    vision: widget.visionId,
                    text: _commentController.text,
                    createdAt: DateTime.now(),
                  ));
                }

                if (allComments.isEmpty) {
                  return const Center(
                    child: Text(
                      'No comments yet',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 16,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: allComments.length + (commentProvider.loadingMoreComments ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == allComments.length) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16.0),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF9ccc65),
                            backgroundColor: Colors.white24,
                          ),
                        ),
                      );
                    }

                    final comment = allComments[index];
                    if (comment.pk == -1) {
                      return CommentItem(
                        comment: comment,
                        itemKey: _newCommentKey,
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CommentItem(
                          comment: comment,
                          itemKey: index == 0 && !_isPostingComment ? _newCommentKey : null,
                          onReply: () {
                            setState(() => _replyingTo = comment);
                            _commentController.text = '@${comment.user.username} ';
                            FocusScope.of(context).requestFocus(FocusNode());
                          },
                        ),
                        if (commentProvider.replies[comment.pk]?.isNotEmpty ?? false)
                          Padding(
                            padding: const EdgeInsets.only(left: 0),
                            child: Column(
                              children: commentProvider.replies[comment.pk]!
                                  .map((reply) => CommentItem(
                                        comment: reply,
                                        isReply: true,
                                      ))
                                  .toList(),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          const Divider(color: Colors.white24),

          // Input Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              children: [
                // Text Input
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    onChanged: (text) => setState(() => _isComposing = text.isNotEmpty),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: _replyingTo != null
                          ? 'Reply to ${_replyingTo!.user.username}'
                          : 'Add a comment...',
                      hintStyle: const TextStyle(color: Colors.white54),
                      border: InputBorder.none,
                    ),
                  ),
                ),

                // Send Button
                IconButton(
                  icon: const Icon(
                    Icons.arrow_circle_right_outlined,
                    color: Color(0xFFDEDEDE),
                  ),
                  onPressed: !_isPostingComment && _isComposing
                      ? () => _handleSubmitted(_commentController.text)
                      : null,
                ),

                // Tip Button
                if (widget.onTipPressed != null)
                  IconButton(
                    icon: const Icon(Icons.attach_money, color: Colors.white),
                    onPressed: widget.onTipPressed,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
