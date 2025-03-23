import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/models/user.dart';
import 'package:pov/providers/CommentProvider.dart';
import 'package:pov/widgets/comments/CommentItem.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';

class CommentRepliesModal extends StatefulWidget {
  final Comment parentComment;
  final VoidCallback? onTipPressed;
  final VoidCallback? onNavigateToProfile;

  const CommentRepliesModal({
    Key? key,
    required this.parentComment,
    this.onTipPressed,
    this.onNavigateToProfile,
  }) : super(key: key);

  @override
  _CommentRepliesModalState createState() => _CommentRepliesModalState();
}

class _CommentRepliesModalState extends State<CommentRepliesModal> {
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isComposing = false;
  bool _isPostingComment = false;
  String? _pendingCommentText;
  final GlobalKey _newCommentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReplies();
    });
    _scrollController.addListener(_onScroll);
  }

  void _loadReplies() {
    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
    commentProvider.getRepliesPaginated(widget.parentComment.pk!);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      final commentProvider = Provider.of<CommentProvider>(context, listen: false);
      commentProvider.loadMoreRepliesPaginated(widget.parentComment.pk!);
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

    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
    
    // Close the keyboard
    FocusScope.of(context).unfocus();
    
    setState(() {
      _isPostingComment = true;
      _pendingCommentText = text;
      _commentController.clear();
      _isComposing = false;
    });

    try {
      await commentProvider.postReply(widget.parentComment.pk!, text);
      await _scrollToComment(_newCommentKey);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to post reply: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPostingComment = false;
          _pendingCommentText = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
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
            bottom: true,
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
                    'Replies',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontFamily: 'GilroyBold',
                    ),
                  ),
                ),

                // Parent comment (highlighted)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.primary.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: CommentItem(
                    comment: widget.parentComment,
                    onReply: () {
                      _commentController.text = '@${widget.parentComment.user.username} ';
                      FocusScope.of(context).requestFocus(FocusNode());
                    },
                    onTipPressed: widget.onTipPressed,
                    onNavigateToProfile: widget.onNavigateToProfile,
                  ),
                ),

                // Replies List
                Expanded(
                  child: Consumer<CommentProvider>(
                    builder: (context, commentProvider, child) {
                      final isLoading = commentProvider.loadingPaginatedReplies[widget.parentComment.pk!] ?? false;
                      final hasError = commentProvider.errorLoadingPaginatedReplies[widget.parentComment.pk!] ?? false;
                      final replies = commentProvider.paginatedReplies[widget.parentComment.pk!] ?? [];
                      final isLoadingMore = commentProvider.loadingMorePaginatedReplies[widget.parentComment.pk!] ?? false;

                      if (isLoading && replies.isEmpty) {
                        return Center(
                          child: CircularProgressIndicator(
                            color: theme.colorScheme.primary,
                            backgroundColor: theme.colorScheme.onSurface.withOpacity(0.1),
                          ),
                        );
                      }

                      if (hasError && replies.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Failed to load replies',
                                style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6)),
                              ),
                              TextButton(
                                onPressed: _loadReplies,
                                child: Text('Retry', style: TextStyle(color: theme.colorScheme.primary)),
                              ),
                            ],
                          ),
                        );
                      }

                      // Add temporary comment if posting
                      final allReplies = [...replies];
                      if (_isPostingComment) {
                        final apiService = commentProvider.commentService.apiService;
                        int? userId;
                        try {
                          userId = int.parse(apiService.id);
                        } catch (e) {
                          userId = -1;
                        }
                        allReplies.insert(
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
                            vision: widget.parentComment.vision,
                            text: _pendingCommentText ?? '',
                            createdAt: DateTime.now(),
                          ),
                        );
                      }

                      if (allReplies.isEmpty) {
                        return Center(
                          child: Text(
                            'No replies yet',
                            style: TextStyle(
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                              fontSize: 16,
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: allReplies.length + (isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == allReplies.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16.0),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: theme.colorScheme.primary,
                                  backgroundColor: theme.colorScheme.onSurface.withOpacity(0.1),
                                ),
                              ),
                            );
                          }

                          final reply = allReplies[index];
                          if (reply.pk == -1) {
                            return CommentItem(
                              comment: reply,
                              itemKey: _newCommentKey,
                              isReply: true,
                              onNavigateToProfile: widget.onNavigateToProfile,
                            );
                          }

                          return CommentItem(
                            comment: reply,
                            itemKey: index == 0 && !_isPostingComment ? _newCommentKey : null,
                            isReply: true,
                            onTipPressed: widget.onTipPressed,
                            onNavigateToProfile: widget.onNavigateToProfile,
                          );
                        },
                      );
                    },
                  ),
                ),

                // Input Field for replies
                Container(
                  padding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 8,
                    bottom: 36,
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
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentController,
                          onChanged: (text) => setState(() => _isComposing = text.isNotEmpty),
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontFamily: 'GilroyRegular',
                            height: 1.3,
                            // Add font fallbacks for emoji support
                            fontFamilyFallback: [
                              'Apple Color Emoji', 
                              'Segoe UI Emoji', 
                              'Noto Color Emoji', 
                              'Android Emoji', 
                              'EmojiSymbols'
                            ],
                          ),
                          // Enable emoji keyboard support
                          keyboardType: TextInputType.multiline,
                          maxLines: null,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            hintText: 'Reply to ${widget.parentComment.user.username}',
                            hintStyle: TextStyle(
                              color: theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: _isPostingComment 
                          ? SizedBox(
                              width: 24, 
                              height: 24, 
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.colorScheme.primary,
                              )
                            )
                          : Icon(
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