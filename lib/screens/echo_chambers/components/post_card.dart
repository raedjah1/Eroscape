import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:povfront/models/echo_chambers/post.dart';
import 'package:povfront/models/echo_chambers/reaction.dart';
import 'package:povfront/models/echo_chambers/media_attachment.dart';
import 'package:povfront/providers/UserProvider.dart';
import 'package:povfront/providers/EchoChambersProvider.dart';
import 'package:provider/provider.dart';

class PostCard extends StatelessWidget {
  final Post post;
  final VoidCallback? onTap;
  final Function(String)? onReply;
  final Function(String)? onShare;
  
  const PostCard({
    Key? key,
    required this.post,
    this.onTap,
    this.onReply,
    this.onShare,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    final currentUser = Provider.of<UserProvider>(context).user;
    final echoChambersProvider = Provider.of<EchoChambersProvider>(context);
    
    // Check if current user has liked this post
    bool isLiked = false;
    bool isDisliked = false;
    
    if (post.reactions != null && currentUser != null) {
      isLiked = post.reactions!.any((reaction) => 
        reaction.type == ReactionType.like && 
        reaction.user.id == currentUser.id);
      
      isDisliked = post.reactions!.any((reaction) => 
        reaction.type == ReactionType.dislike && 
        reaction.user.id == currentUser.id);
    }
    
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
      elevation: 2.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.0),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Author info
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: post.author.profilePictureUrl != null
                        ? NetworkImage(post.author.profilePictureUrl!)
                        : null,
                    child: post.author.profilePictureUrl == null
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.author.displayName ?? 'Anonymous',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '@${post.author.username ?? 'anonymous'}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    timeago.format(post.createdAt),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              
              // Post content
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                child: Text(
                  post.content,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              
              // Media attachments
              if (post.mediaAttachments != null && post.mediaAttachments!.isNotEmpty)
                _buildMediaAttachments(),
              
              // Post stats and actions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Like button
                  _buildActionButton(
                    icon: isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                    label: '${post.likesCount}',
                    color: isLiked ? Theme.of(context).primaryColor : null,
                    onTap: () {
                      if (currentUser == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please sign in to like posts')),
                        );
                        return;
                      }
                      
                      if (isLiked) {
                        echoChambersProvider.unlikePost(post.id);
                      } else {
                        echoChambersProvider.likePost(post.id);
                        // If the post was disliked, remove the dislike
                        if (isDisliked) {
                          echoChambersProvider.undislikePost(post.id);
                        }
                      }
                    },
                  ),
                  
                  // Dislike button
                  _buildActionButton(
                    icon: isDisliked ? Icons.thumb_down : Icons.thumb_down_outlined,
                    label: '${post.dislikesCount}',
                    color: isDisliked ? Colors.red : null,
                    onTap: () {
                      if (currentUser == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please sign in to dislike posts')),
                        );
                        return;
                      }
                      
                      if (isDisliked) {
                        echoChambersProvider.undislikePost(post.id);
                      } else {
                        echoChambersProvider.dislikePost(post.id);
                        // If the post was liked, remove the like
                        if (isLiked) {
                          echoChambersProvider.unlikePost(post.id);
                        }
                      }
                    },
                  ),
                  
                  // Reply button
                  _buildActionButton(
                    icon: Icons.chat_bubble_outline,
                    label: '${post.repliesCount}',
                    onTap: () {
                      if (onReply != null) {
                        onReply!(post.id);
                      }
                    },
                  ),
                  
                  // Share button
                  _buildActionButton(
                    icon: Icons.share_outlined,
                    label: '${post.sharesCount}',
                    onTap: () {
                      if (onShare != null) {
                        onShare!(post.id);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  // Build media attachments
  Widget _buildMediaAttachments() {
    if (post.mediaAttachments == null || post.mediaAttachments!.isEmpty) {
      return const SizedBox.shrink();
    }
    
    // For simplicity, show only the first attachment
    // In a real app, you might want to implement a carousel or grid for multiple attachments
    final attachment = post.mediaAttachments!.first;
    
    switch (attachment.type) {
      case 'image':
        return ClipRRect(
          borderRadius: BorderRadius.circular(12.0),
          child: Image.network(
            attachment.url,
            width: double.infinity,
            height: 200,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: double.infinity,
                height: 150,
                color: Colors.grey[300],
                child: const Center(
                  child: Icon(Icons.broken_image, size: 40, color: Colors.grey),
                ),
              );
            },
          ),
        );
      
      case 'video':
        return Container(
          width: double.infinity,
          height: 180,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: attachment.thumbnailUrl != null
              ? Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12.0),
                      child: Image.network(
                        attachment.thumbnailUrl!,
                        width: double.infinity,
                        height: 180,
                        fit: BoxFit.cover,
                      ),
                    ),
                    CircleAvatar(
                      backgroundColor: Colors.black54,
                      radius: 24,
                      child: Icon(
                        Icons.play_arrow,
                        size: 32,
                        color: Colors.white,
                      ),
                    ),
                  ],
                )
              : Center(
                  child: Icon(
                    Icons.play_circle_filled,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
        );
      
      case 'link':
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 8),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (attachment.thumbnailUrl != null)
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12.0),
                    topRight: Radius.circular(12.0),
                  ),
                  child: Image.network(
                    attachment.thumbnailUrl!,
                    width: double.infinity,
                    height: 120,
                    fit: BoxFit.cover,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (attachment.title != null)
                      Text(
                        attachment.title!,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    if (attachment.description != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          attachment.description!,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        attachment.url,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      
      case 'document':
        return Container(
          margin: const EdgeInsets.only(top: 8, bottom: 8),
          padding: const EdgeInsets.all(12.0),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Row(
            children: [
              Icon(Icons.insert_drive_file, size: 36, color: Colors.blueGrey),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attachment.title ?? 'Document',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    if (attachment.description != null)
                      Text(
                        attachment.description!,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      
      default:
        return const SizedBox.shrink();
    }
  }

  // Build action button (like, dislike, reply, share)
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    Color? color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: color,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: color ?? Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }
} 