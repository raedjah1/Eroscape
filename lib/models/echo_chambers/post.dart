import 'user.dart';
import 'reaction.dart';
import 'media_attachment.dart';

class Post {
  final String id;
  final String content;
  final User author;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<MediaAttachment>? mediaAttachments;
  final List<Reaction>? reactions;
  final int likesCount;
  final int dislikesCount;
  final int repliesCount;
  final int sharesCount;
  final bool isPinned;
  final bool isModerated;
  final Post? replyTo;
  final String? topicId;
  
  const Post({
    required this.id,
    required this.content,
    required this.author,
    required this.createdAt,
    this.updatedAt,
    this.mediaAttachments,
    this.reactions,
    this.likesCount = 0,
    this.dislikesCount = 0,
    this.repliesCount = 0,
    this.sharesCount = 0,
    this.isPinned = false,
    this.isModerated = false,
    this.replyTo,
    this.topicId,
  });
  
  // Factory constructor to create a Post from JSON
  factory Post.fromJson(Map<String, dynamic> json) {
    // Parse author
    final authorJson = json['author'] ?? {};
    final author = User.fromJson(authorJson);
    
    // Parse media attachments if available
    List<MediaAttachment>? mediaAttachments;
    if (json['mediaAttachments'] != null) {
      mediaAttachments = (json['mediaAttachments'] as List)
          .map((attachment) => MediaAttachment.fromJson(attachment))
          .toList();
    }
    
    // Parse reactions if available
    List<Reaction>? reactions;
    if (json['reactions'] != null) {
      reactions = (json['reactions'] as List)
          .map((reaction) => Reaction.fromJson(reaction))
          .toList();
    }
    
    // Parse replyTo if available
    Post? replyTo;
    if (json['replyTo'] != null) {
      replyTo = Post.fromJson(json['replyTo']);
    }
    
    return Post(
      id: json['id'] ?? '',
      content: json['content'] ?? '',
      author: author,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt'])
          : null,
      mediaAttachments: mediaAttachments,
      reactions: reactions,
      likesCount: json['likesCount'] ?? 0,
      dislikesCount: json['dislikesCount'] ?? 0,
      repliesCount: json['repliesCount'] ?? 0,
      sharesCount: json['sharesCount'] ?? 0,
      isPinned: json['isPinned'] ?? false,
      isModerated: json['isModerated'] ?? false,
      replyTo: replyTo,
      topicId: json['topicId'],
    );
  }
  
  // Convert a Post instance to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'author': author.toJson(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'mediaAttachments': mediaAttachments?.map((attachment) => attachment.toJson()).toList(),
      'reactions': reactions?.map((reaction) => reaction.toJson()).toList(),
      'likesCount': likesCount,
      'dislikesCount': dislikesCount,
      'repliesCount': repliesCount,
      'sharesCount': sharesCount,
      'isPinned': isPinned,
      'isModerated': isModerated,
      'replyTo': replyTo?.toJson(),
      'topicId': topicId,
    };
  }
  
  // Create a copy of this Post with the given fields replaced
  Post copyWith({
    String? id,
    String? content,
    User? author,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<MediaAttachment>? mediaAttachments,
    List<Reaction>? reactions,
    int? likesCount,
    int? dislikesCount,
    int? repliesCount,
    int? sharesCount,
    bool? isPinned,
    bool? isModerated,
    Post? replyTo,
    String? topicId,
  }) {
    return Post(
      id: id ?? this.id,
      content: content ?? this.content,
      author: author ?? this.author,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      mediaAttachments: mediaAttachments ?? this.mediaAttachments,
      reactions: reactions ?? this.reactions,
      likesCount: likesCount ?? this.likesCount,
      dislikesCount: dislikesCount ?? this.dislikesCount,
      repliesCount: repliesCount ?? this.repliesCount,
      sharesCount: sharesCount ?? this.sharesCount,
      isPinned: isPinned ?? this.isPinned,
      isModerated: isModerated ?? this.isModerated,
      replyTo: replyTo ?? this.replyTo,
      topicId: topicId ?? this.topicId,
    );
  }

  // Static method to generate mock posts for a topic
  static List<Post> getMockPostsForTopic(String topicId) {
    final mockUsers = User.getMockUsers();
    
    return [
      Post(
        id: '${topicId}_post_1',
        content: 'Just started exploring this topic. Anyone have recommendations for beginners?',
        author: mockUsers[2], // wanderlust
        createdAt: DateTime.now().subtract(const Duration(days: 3, hours: 5)),
        likesCount: 12,
        repliesCount: 4,
        topicId: topicId,
      ),
      Post(
        id: '${topicId}_post_2',
        content: 'Check out this amazing resource I found on the subject! It helped me a lot when I was starting out.',
        author: mockUsers[0], // tech_guru
        createdAt: DateTime.now().subtract(const Duration(days: 2, hours: 12)),
        likesCount: 28,
        repliesCount: 7,
        sharesCount: 3,
        isPinned: true,
        topicId: topicId,
      ),
      Post(
        id: '${topicId}_post_3',
        content: 'I\'ve been researching this topic for my next project. Here\'s what I\'ve discovered so far...',
        author: mockUsers[1], // photo_master
        createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 7)),
        likesCount: 45,
        repliesCount: 12,
        sharesCount: 6,
        topicId: topicId,
      ),
      Post(
        id: '${topicId}_post_4',
        content: 'Hosting a live session about this topic next week. Drop your questions below!',
        author: mockUsers[4], // fitness_pro
        createdAt: DateTime.now().subtract(const Duration(hours: 14)),
        likesCount: 32,
        repliesCount: 18,
        topicId: topicId,
      ),
      Post(
        id: '${topicId}_post_5',
        content: 'What do you all think about the latest developments in this field? Are they as groundbreaking as everyone says?',
        author: mockUsers[3], // chef_delights
        createdAt: DateTime.now().subtract(const Duration(hours: 6)),
        likesCount: 17,
        repliesCount: 9,
        sharesCount: 2,
        topicId: topicId,
      ),
    ];
  }
} 