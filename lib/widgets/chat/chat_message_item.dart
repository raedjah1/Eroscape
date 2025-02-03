import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/chat_message.dart';

class ChatMessageItem extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback onReport;
  final VoidCallback? onBan;
  final bool showBanOption;

  const ChatMessageItem({
    super.key,
    required this.message,
    required this.onReport,
    this.onBan,
    this.showBanOption = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Picture
          CircleAvatar(
            radius: 16,
            backgroundImage: message.profilePictureUrl != null && message.profilePictureUrl!.isNotEmpty
                ? CachedNetworkImageProvider(message.profilePictureUrl!)
                : null,
            child: message.profilePictureUrl == null || message.profilePictureUrl!.isEmpty
                ? Text(message.username.substring(0, 1).toUpperCase())
                : null,
          ),
          const SizedBox(width: 8),
          // Message Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      message.username,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (message.isVerified)
                      const Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Icon(
                          Icons.verified,
                          color: Colors.blue,
                          size: 14,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  message.message,
                  style: const TextStyle(color: Colors.white),
                ),
                if (message.isTip && message.tipAmount != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Tipped \$${message.tipAmount!.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Color(0xFF9DC45A),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Report/Ban Button
          IconButton(
            icon: Icon(
              showBanOption ? Icons.cancel : Icons.flag_outlined,
              color: showBanOption ? Colors.red : Colors.white54,
              size: 20,
            ),
            onPressed: showBanOption ? onBan : onReport,
          ),
        ],
      ),
    );
  }
} 