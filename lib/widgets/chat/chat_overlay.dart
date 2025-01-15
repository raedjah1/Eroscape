import 'package:flutter/material.dart';
import 'package:pov/models/chat_message.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/services/live_chat_service.dart';
import 'package:pov/widgets/chat/chat_input.dart';
import 'package:pov/widgets/chat/chat_message_item.dart';

class ChatOverlay extends StatefulWidget {
  final Vision vision;
  final Function()? onTipPressed;

  const ChatOverlay({
    super.key,
    required this.vision,
    this.onTipPressed,
  });

  @override
  State<ChatOverlay> createState() => _ChatOverlayState();
}

class _ChatOverlayState extends State<ChatOverlay> {
  final LiveChatService _chatService = LiveChatService();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isNearBottom = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _chatService.initializeChat(widget.vision);
    _setupScrollListener();
    _listenToMessages();
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      // Check if we're near the top to load more messages
      if (_scrollController.position.pixels <= 100) {
        _chatService.loadMoreMessages();
      }

      // Track if we're near the bottom for auto-scrolling
      setState(() {
        _isNearBottom = _scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 100;
      });
    });
  }

  void _listenToMessages() {
    _chatService.messagesStream.listen((messages) {
      setState(() {
        // Always update loading state
        _isLoading = false;
        
        if (messages.isNotEmpty) {
          // Add new messages
          _messages.addAll(messages);
          // Sort by timestamp (newest first)
          _messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        }
      });

      // Auto-scroll to bottom for new messages if we were already near bottom
      if (_isNearBottom || _isLoading) {
        _scrollToBottom();
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleReport(ChatMessage message) {
    // TODO: Implement report functionality
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Message'),
        content: const Text('Are you sure you want to report this message?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              // TODO: Call report API
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Message reported')),
              );
            },
            child: const Text('Report'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _chatService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Column(
        children: [
          // Messages List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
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
                        reverse: true, // Display newest messages at the bottom
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          return ChatMessageItem(
                            message: message,
                            onReport: () => _handleReport(message),
                          );
                        },
                      ),
          ),

          // Input Field
          ChatInput(
            onSendMessage: _chatService.sendMessage,
            onTipPressed: widget.onTipPressed,
          ),
        ],
      ),
    );
  }
} 