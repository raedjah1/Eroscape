import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/providers/CommentProvider.dart';
import 'package:pov/widgets/comments/CommentItem.dart';

class CommentRepliesBottomSheet extends StatefulWidget {
  final Comment parentComment;
  final VoidCallback? onNavigateToProfile;

  const CommentRepliesBottomSheet({
    super.key,
    required this.parentComment,
    this.onNavigateToProfile,
  });

  @override
  State<CommentRepliesBottomSheet> createState() => _CommentRepliesBottomSheetState();
}

class _CommentRepliesBottomSheetState extends State<CommentRepliesBottomSheet> {
  final TextEditingController _replyController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = true;
  bool _isPostingReply = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReplies();
    });
    
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _replyController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      final commentProvider = Provider.of<CommentProvider>(context, listen: false);
      if (!commentProvider.loadingMoreComments && commentProvider.nextPageUrl != null) {
        commentProvider.loadMoreComments(widget.parentComment.pk!);
      }
    }
  }

  Future<void> _loadReplies() async {
    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
    await commentProvider.getReplies(widget.parentComment.pk!);
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _handleSubmitReply() async {
    if (_replyController.text.trim().isEmpty || _isPostingReply) return;

    setState(() {
      _isPostingReply = true;
    });

    final commentProvider = Provider.of<CommentProvider>(context, listen: false);
    final success = await commentProvider.postReply(
      widget.parentComment.pk!,
      _replyController.text.trim(),
    );

    if (mounted) {
      setState(() {
        _isPostingReply = false;
      });

      if (success) {
        _replyController.clear();
        // Scroll to bottom to show new reply
        await _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Replies',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24, height: 1),
          Expanded(
            child: Consumer<CommentProvider>(
              builder: (context, commentProvider, child) {
                if (_isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                final List<Comment> replies = (commentProvider.replies as List<Comment>?) ?? [];
                
                if (replies.isEmpty) {
                  return const Center(
                    child: Text(
                      'No replies yet',
                      style: TextStyle(color: Colors.white54),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  itemCount: replies.length + (commentProvider.loadingMoreComments ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == replies.length) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    return CommentItem(
                      comment: replies[index],
                      isReply: true,
                      onNavigateToProfile: widget.onNavigateToProfile,
                    );
                  },
                );
              },
            ),
          ),
          const Divider(color: Colors.white24, height: 1),
          Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 8,
              bottom: MediaQuery.of(context).viewInsets.bottom + 8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _replyController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Reply to ${widget.parentComment.user.username}...',
                      hintStyle: const TextStyle(color: Colors.white54),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.1),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _isPostingReply
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send, color: Colors.white),
                  onPressed: _isPostingReply ? null : _handleSubmitReply,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 