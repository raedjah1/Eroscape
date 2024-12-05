// The CommentModal widget is used to display and manage comments for a specific vision. It fetches comments, displays them, allows users to post new comments, and handles errors and loading states. The widget interacts with the APIIntegrationService to perform these actions.
//
// Key Features
// Fetches and displays comments for a given vision.
// Allows users to post new comments.
// Displays loading and error states.
// Updates the comment list dynamically.

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/services/api/comment_service.dart';
import 'package:pov/utils/text_styles.dart';
import 'package:pov/widgets/comments/CommentWidget.dart';
import 'package:pov/widgets/detector/delayed_gesture_detector.dart';
import 'package:pov/utils/functions.dart';

import '../../providers/CommentProvider.dart';
 // Ensure this file exists


class CommentModal extends StatefulWidget {
  final int visionId;

  const CommentModal({super.key, required this.visionId});

  @override
  _CommentModalState createState() => _CommentModalState();
}

class _CommentModalState extends State<CommentModal> {
  late TextEditingController _commentTextController;

  @override
  void initState() {
    super.initState();
    _commentTextController = TextEditingController();
    _fetchComments();
  }

  Future<void> _fetchComments() async {
    final commentProvider = context.read<CommentProvider>();
    await commentProvider.getComments(widget.visionId);
  }

  @override
  void dispose() {
    _commentTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CommentProvider>.value(
      value: context.read<CommentProvider>(),
      child: Container(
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
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 20),
              child: Consumer<CommentProvider>(
                builder: (context, provider, child) {
                  return Text(
                    provider.loadingComments
                        ? 'Loading...'
                        : provider.errorLoadingComments
                        ? "There's an error"
                        : '${provider.comments.length} comments',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 17,
                      color: Colors.white,
                    ),
                  );
                },
              ),
            ),
            Consumer<CommentProvider>(
              builder: (context, provider, child) {
                return SizedBox(
                  height: MediaQuery.of(context).size.height * 0.4,
                  child: provider.loadingComments
                      ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF9ccc65),
                      backgroundColor: Colors.white,
                    ),
                  )
                      : provider.errorLoadingComments
                      ? const Center(
                    child: Text(
                      'There was an error! Please try again!',
                      style: commentTypedTextStyle,
                    ),
                  )
                      : provider.comments.isEmpty
                      ? const Center(
                    child: Text(
                      'There are no comments',
                      style: commentTypedTextStyle,
                    ),
                  )
                      : ListView.builder(
                    shrinkWrap: true,
                    physics: const ScrollPhysics(),
                    itemCount: provider.comments.length,
                    itemBuilder: (context, index) {
                      return CommentWidget(
                        comment: provider.comments[index],
                        callback: (bool replying, Comment comment) {
                          setState(() {
                            // Handle reply action
                          });
                        },
                      );
                    },
                  ),
                );
              },
            ),
            const Divider(color: Colors.white),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: TextField(
                style: commentTypedTextStyle,
                maxLines: 1,
                controller: _commentTextController,
                decoration: InputDecoration(
                  hintText: 'Add comment',
                  hintStyle: commentTypedTextStyle,
                  fillColor: const Color(0x00343434),
                  filled: true,
                  suffixIcon: Consumer<CommentProvider>(
                    builder: (context, provider, child) {
                      return DelayedGestureDetector(
                        onTap: () async {
                          if (!provider.loadingComments) {
                            String commentText = _commentTextController.text;
                            if (commentText.isEmpty) {
                              showToast('Comment cannot be empty');
                              return;
                            }
                            _commentTextController.clear();
                            showToast('Posting Comment');
                            final response = await provider.commentService.postComment(
                              widget.visionId,
                              commentText,
                            );
                            if (!response.containsKey('error')) {
                              showToast('Comment Posted!');
                              Comment newComment = Comment.fromJson(response['data']);
                              provider.addCommentToCommentsList(newComment);
                            } else {
                              showToast('There was an error posting the comment');
                            }
                          }
                        },
                        child: const Icon(
                          Icons.arrow_circle_right_outlined,
                          color: Color(0xFFDEDEDE),
                        ),
                      );
                    },
                  ),
                  border: const OutlineInputBorder(
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
