import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pov/models/chat_message.dart';
import 'package:pov/models/vision_request.dart';
import 'package:pov/services/request_chat_service.dart';
import 'package:pov/widgets/chat/chat_message_item.dart';
import 'package:pov/themes/constants.dart';
import 'package:flutter/services.dart';
import 'package:pov/widgets/bottomsheets/report_bottomsheet.dart';
import 'package:provider/provider.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class VisionRequestChatBottomSheet extends StatefulWidget {
  final VisionRequest request;

  const VisionRequestChatBottomSheet({
    super.key,
    required this.request,
  });

  @override
  _VisionRequestChatBottomSheetState createState() => _VisionRequestChatBottomSheetState();
}

class _VisionRequestChatBottomSheetState extends State<VisionRequestChatBottomSheet> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late RequestChatService _chatService;
  List<ChatMessage> _messages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeChat();
    _scrollController.addListener(_onScroll);
  }

  void _initializeChat() async {
    _chatService = RequestChatService();
    
    // Check authentication first
    final authStatus = await _chatService.checkAuthentication();
    if (!authStatus['isAuthenticated']) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authStatus['error'] ?? 'Authentication failed'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    _chatService.initializeChat(widget.request);
    _chatService.messagesStream.listen(
      (messages) {
        if (mounted) {
          setState(() {
            if (_messages.isEmpty) {
              _messages = messages;
            } else {
              _messages.insertAll(0, messages);
            }
            _isLoading = false;
          });
          _autoScrollToBottom();
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error loading messages: $error'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
    );
  }

  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      _chatService.loadMoreMessages();
    }
  }

  void _autoScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.minScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendMessage() async {
    print('Handling send message');
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    try {
      print('Sending message: $message');

      FocusScope.of(context).unfocus();
      
      // Get user info to create a temporary message
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      final username = prefs.getString('username');
      final profilePicUrl = prefs.getString('profile_picture_url');
      final isVerified = prefs.getBool('is_verified') ?? false;
      
      if (userId == null || username == null) {
        throw Exception('User not authenticated');
      }
      
      // Add message to UI immediately for better user experience
      setState(() {
        _messages.insert(0, ChatMessage(
          userId: userId,
          username: username,
          message: message,
          profilePictureUrl: profilePicUrl ?? '',
          isVerified: isVerified,
          timestamp: Timestamp.now(),
          isTip: false,
        ));
      });
      
      // Clear text field immediately
      _messageController.clear();
      
      // Auto scroll to show the new message
      _autoScrollToBottom();
      
      // Send message to server
      final result = await _chatService.sendMessage(message);
      print('Send result: $result');
      
      if (!result['success']) {
        // If sending fails, remove the temporary message
        if (mounted) {
          setState(() {
            _messages.removeAt(0);
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['error'] ?? 'Failed to send message'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('Error sending message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending message: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _handleReportMessage(ChatMessage message) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ReportBottomSheet(
        type: 'chat',
        reportedUserId: message.userId,
        chatMessage: message.message,
      ),
    );
  }

  Widget _buildRequestInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.request.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontFamily: 'GilroyBold',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.request.description,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontFamily: 'GilroyMedium',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.request.statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  widget.request.statusDisplay,
                  style: TextStyle(
                    color: widget.request.statusColor,
                    fontSize: 12,
                    fontFamily: 'GilroyMedium',
                  ),
                ),
              ),
              if (widget.request.budget != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: primaryColorLight.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/pov_coin.svg',
                        width: 16,
                        height: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${(widget.request.budget!).toInt()}',
                        style: const TextStyle(
                          color: primaryColorLight,
                          fontSize: 12,
                          fontFamily: 'GilroyMedium',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: KeyboardAvoidingView(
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
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Request Chat',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 17,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: Colors.grey[800],
                        backgroundImage: widget.request.creator.profilePicUrl != null && widget.request.creator.profilePicUrl!.isNotEmpty
                            ? CachedNetworkImageProvider(widget.request.creator.profilePicUrl!)
                            : null,
                        child: widget.request.creator.profilePicUrl == null || widget.request.creator.profilePicUrl!.isEmpty
                            ? const Icon(Icons.person, size: 16, color: Colors.white)
                            : null,
                      ),
                    ],
                  ),
                ),

                // Request Info
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildRequestInfo(),
                ),

                const SizedBox(height: 16),

                // Messages List - Wrap in Expanded
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: primaryColorLight,
                            backgroundColor: Colors.white24,
                          ),
                        )
                      : _messages.isEmpty
                          ? const Center(
                              child: Text(
                                'No messages yet',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 16,
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              reverse: true,
                              itemCount: _messages.length,
                              itemBuilder: (context, index) {
                                final message = _messages[index];
                                return ChatMessageItem(
                                  message: message,
                                  onReport: () => _handleReportMessage(message),
                                );
                              },
                            ),
                ),

                const Divider(color: Colors.white24),

                // Input Field
                Padding(
                  padding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    bottom: 16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(color: Colors.white),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _handleSendMessage(),
                          decoration: const InputDecoration(
                            hintText: 'Type your message...',
                            hintStyle: TextStyle(color: Colors.white54),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.send_rounded,
                          color: primaryColorLight,
                        ),
                        onPressed: () {
                          print('Send button pressed');
                          _handleSendMessage();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _chatService.dispose();
    super.dispose();
  }
}

class KeyboardAvoidingView extends StatelessWidget {
  final Widget child;

  const KeyboardAvoidingView({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      padding: EdgeInsets.zero,
      child: child,
    );
  }
}
