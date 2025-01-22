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
      setState(() {
        _replyingTo = null;
        _pendingComment = null;
        _isPostingComment = false;
        _commentController.clear();
        _isComposing = false;
      });
      _loadComments();
    }
  }

  void _loadComments() {
    final commentProvider =
        Provider.of<CommentProvider>(context, listen: false);
    commentProvider.getComments(widget.visionId);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final commentProvider =
          Provider.of<CommentProvider>(context, listen: false);
      commentProvider.loadMoreComments(widget.visionId);
    }
  }

  Future<void> _scrollToComment(GlobalKey key) async {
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

    final commentProvider =
        Provider.of<CommentProvider>(context, listen: false);

    setState(() {
      _isPostingComment = true;
      _commentController.clear();
      _isComposing = false;
    });

    try {
      if (_replyingTo != null) {
        await commentProvider.postReply(_replyingTo!.pk!, text);
        setState(() => _replyingTo = null);
        await _scrollToComment(_newCommentKey);
      } else {
        await commentProvider.postComment(widget.visionId, text);
        if (_scrollController.hasClients) {
          await _scrollController.animateTo(
            _scrollController.position.minScrollExtent,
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
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Header
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 16),
                    child: Text(
                      'Comments',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontFamily: 'GilroyBold',
                      ),
                    ),
                  ),

                  // Comments List
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.6,
                    ),
                    child: Consumer<CommentProvider>(
                      builder: (context, commentProvider, child) {
                        if (commentProvider.loadingComments &&
                            commentProvider.comments.isEmpty) {
                          return Center(
                            child: CircularProgressIndicator(
                              color: theme.colorScheme.primary,
                              backgroundColor:
                                  theme.colorScheme.onSurface.withOpacity(0.1),
                            ),
                          );
                        }

                        if (commentProvider.errorLoadingComments &&
                            commentProvider.comments.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Failed to load comments',
                                  style: TextStyle(
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.6)),
                                ),
                                TextButton(
                                  onPressed: _loadComments,
                                  child: Text('Retry',
                                      style: TextStyle(
                                          color: theme.colorScheme.primary)),
                                ),
                              ],
                            ),
                          );
                        }

                        final allComments = [...commentProvider.comments];
                        if (_isPostingComment) {
                          final apiService =
                              commentProvider.commentService.apiService;
                          int? userId;
                          try {
                            userId = int.parse(apiService.id);
                          } catch (e) {
                            userId = -1;
                          }
                          allComments.insert(
                              0,
                              Comment(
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
                          return Center(
                            child: Text(
                              'No comments yet',
                              style: TextStyle(
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.6),
                                fontSize: 16,
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          shrinkWrap: true,
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: allComments.length +
                              (commentProvider.loadingMoreComments ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == allComments.length) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16.0),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: theme.colorScheme.primary,
                                    backgroundColor: theme.colorScheme.onSurface
                                        .withOpacity(0.1),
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
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CommentItem(
                                  comment: comment,
                                  itemKey: index == 0 && !_isPostingComment
                                      ? _newCommentKey
                                      : null,
                                  onReply: () {
                                    setState(() => _replyingTo = comment);
                                    _commentController.text =
                                        '@${comment.user.username} ';
                                    FocusScope.of(context)
                                        .requestFocus(FocusNode());
                                  },
                                ),
                                if (commentProvider
                                        .replies[comment.pk]?.isNotEmpty ??
                                    false)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 32),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children:
                                          commentProvider.replies[comment.pk]!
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

                  // Input Field
                  Container(
                    padding: EdgeInsets.only(
                      left: 16,
                      right: 16,
                      top: 8,
                      bottom: MediaQuery.of(context).viewInsets.bottom + 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border(
                        top: BorderSide(
                          color: theme.colorScheme.onSurface.withOpacity(0.1),
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentController,
                            onChanged: (text) =>
                                setState(() => _isComposing = text.isNotEmpty),
                            style:
                                TextStyle(color: theme.colorScheme.onSurface),
                            decoration: InputDecoration(
                              hintText: _replyingTo != null
                                  ? 'Reply to ${_replyingTo!.user.username}'
                                  : 'Add a comment...',
                              hintStyle: TextStyle(
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.6),
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.arrow_circle_right_outlined,
                            color: !_isPostingComment && _isComposing
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface.withOpacity(0.4),
                          ),
                          onPressed: !_isPostingComment && _isComposing
                              ? () => _handleSubmitted(_commentController.text)
                              : null,
                        ),
                        if (widget.onTipPressed != null)
                          IconButton(
                            icon: Icon(
                              Icons.attach_money,
                              color: theme.colorScheme.primary,
                            ),
                            onPressed: widget.onTipPressed,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
