import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pov/models/chat_message.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/screens/creator_screens/creator_profile_screen.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:provider/provider.dart';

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
          GestureDetector(
            onTap: () async {
              // Navigate to creator profile when profile picture is clicked
              final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
              
              // Show loading indicator
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Loading creator profile...'),
                  duration: Duration(seconds: 1),
                ),
              );
              
              try {
                // Search for the creator by username
                final creators = await profileProvider.searchCreators(message.username);
                
                if (creators.isNotEmpty) {
                  // Find the creator that matches the user ID
                  final creator = creators.firstWhere(
                    (c) => c.username == message.username,
                    orElse: () => Creator(
                      pk: message.userId,
                      username: message.username,
                      profilePicUrl: message.profilePictureUrl,
                      isVerified: message.isVerified,
                      subscriptionPrice: 0.0,
                      subscribers: 0,
                    ),
                  );
                  
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CreatorProfileScreen(
                        creator: creator,
                      ),
                    ),
                  );
                } else {
                  // If no creator found, use the basic info we have
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CreatorProfileScreen(
                        creator: Creator(
                          pk: message.userId,
                          username: message.username,
                          profilePicUrl: message.profilePictureUrl,
                          isVerified: message.isVerified,
                          subscriptionPrice: 0.0,
                          subscribers: 0,
                        ),
                      ),
                    ),
                  );
                }
              } catch (e) {
                // If there's an error, use the basic info we have
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CreatorProfileScreen(
                      creator: Creator(
                        pk: message.userId,
                        username: message.username,
                        profilePicUrl: message.profilePictureUrl,
                        isVerified: message.isVerified,
                        subscriptionPrice: 0.0,
                        subscribers: 0,
                      ),
                    ),
                  ),
                );
              }
            },
            child: CircleAvatar(
              radius: 16,
              backgroundImage: message.profilePictureUrl != null && message.profilePictureUrl!.isNotEmpty
                  ? CachedNetworkImageProvider(message.profilePictureUrl!)
                  : null,
              child: message.profilePictureUrl == null || message.profilePictureUrl!.isEmpty
                  ? Text(message.username.substring(0, 1).toUpperCase())
                  : null,
            ),
          ),
          const SizedBox(width: 8),
          // Message Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        // Navigate to creator profile when username is clicked
                        final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
                        
                        // Show loading indicator
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Loading creator profile...'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                        
                        try {
                          // Search for the creator by username
                          final creators = await profileProvider.searchCreators(message.username);
                          
                          if (creators.isNotEmpty) {
                            // Find the creator that matches the user ID
                            final creator = creators.firstWhere(
                              (c) => c.username == message.username,
                              orElse: () => Creator(
                                pk: message.userId,
                                username: message.username,
                                profilePicUrl: message.profilePictureUrl,
                                isVerified: message.isVerified,
                                subscriptionPrice: 0.0,
                                subscribers: 0,
                              ),
                            );
                            
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CreatorProfileScreen(
                                  creator: creator,
                                ),
                              ),
                            );
                          } else {
                            // If no creator found, use the basic info we have
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CreatorProfileScreen(
                                  creator: Creator(
                                    pk: message.userId,
                                    username: message.username,
                                    profilePicUrl: message.profilePictureUrl,
                                    isVerified: message.isVerified,
                                    subscriptionPrice: 0.0,
                                    subscribers: 0,
                                  ),
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          // If there's an error, use the basic info we have
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CreatorProfileScreen(
                                creator: Creator(
                                  pk: message.userId,
                                  username: message.username,
                                  profilePicUrl: message.profilePictureUrl,
                                  isVerified: message.isVerified,
                                  subscriptionPrice: 0.0,
                                  subscribers: 0,
                                ),
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(
                        message.username,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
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
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamilyFallback: [
                      'Apple Color Emoji',
                      'Segoe UI Emoji',
                      'Noto Color Emoji',
                      'Android Emoji',
                      'EmojiSymbols'
                    ],
                  ),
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