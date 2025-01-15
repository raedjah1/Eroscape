import 'package:flutter/material.dart';
import 'package:pov/models/chat_message.dart';
import 'package:pov/models/visions.dart';
import 'package:pov/services/live_chat_service.dart';
import 'package:pov/widgets/chat/chat_message_item.dart';
import 'package:pov/utils/text_styles.dart';
import 'package:pov/widgets/detector/delayed_gesture_detector.dart';

class ChatModal extends StatefulWidget {
  final Vision vision;
  final VoidCallback? onTipPressed;

  const ChatModal({
    super.key,
    required this.vision,
    this.onTipPressed,
  });

  @override
  _ChatModalState createState() => _ChatModalState();
}

class _ChatModalState extends State<ChatModal> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late LiveChatService _chatService;
  List<ChatMessage> _messages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeChat();
    _scrollController.addListener(_onScroll);
  }

  void _initializeChat() {
    _chatService = LiveChatService();
    _chatService.initializeChat(widget.vision);
    _chatService.messagesStream.listen((messages) {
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
    });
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
    final message = _messageController.text.trim();
    if (message.isNotEmpty) {
      await _chatService.sendMessage(message);
      _messageController.clear();
    }
  }

  void _handleReport(ChatMessage message) {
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
              // TODO: Implement report API call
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
              'Live Chat',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 17,
                color: Colors.white,
              ),
            ),
          ),

          // Messages List
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.4,
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF9ccc65),
                      backgroundColor: Colors.white,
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

          const Divider(color: Colors.white24),

          // Input Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              children: [
                // Text Input
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'Type to chat...',
                      hintStyle: TextStyle(color: Colors.white54),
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
                  onPressed: _handleSendMessage,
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
    _messageController.dispose();
    _scrollController.dispose();
    _chatService.dispose();
    super.dispose();
  }
} 