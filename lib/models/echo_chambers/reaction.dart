import 'package:flutter/material.dart';
import 'user.dart';

/// Defines types of reactions a user can have to a post
enum ReactionType {
  like,
  dislike,
  love,
  laugh,
  wow,
  sad,
  angry,
}

/// Extension methods for ReactionType
extension ReactionTypeExtension on ReactionType {
  /// Get a string representation of the reaction type
  String get value {
    switch (this) {
      case ReactionType.like:
        return 'like';
      case ReactionType.dislike:
        return 'dislike';
      case ReactionType.love:
        return 'love';
      case ReactionType.laugh:
        return 'laugh';
      case ReactionType.wow:
        return 'wow';
      case ReactionType.sad:
        return 'sad';
      case ReactionType.angry:
        return 'angry';
      default:
        return 'like';
    }
  }
  
  /// Get an icon for this reaction type
  IconData get icon {
    switch (this) {
      case ReactionType.like:
        return Icons.thumb_up;
      case ReactionType.dislike:
        return Icons.thumb_down;
      case ReactionType.love:
        return Icons.favorite;
      case ReactionType.laugh:
        return Icons.emoji_emotions;
      case ReactionType.wow:
        return Icons.sentiment_satisfied_alt;
      case ReactionType.sad:
        return Icons.sentiment_dissatisfied;
      case ReactionType.angry:
        return Icons.sentiment_very_dissatisfied;
      default:
        return Icons.thumb_up;
    }
  }
  
  /// Get a color for this reaction type
  Color get color {
    switch (this) {
      case ReactionType.like:
        return Colors.blue;
      case ReactionType.dislike:
        return Colors.red;
      case ReactionType.love:
        return Colors.pink;
      case ReactionType.laugh:
        return Colors.amber;
      case ReactionType.wow:
        return Colors.purple;
      case ReactionType.sad:
        return Colors.indigo;
      case ReactionType.angry:
        return Colors.deepOrange;
      default:
        return Colors.blue;
    }
  }
  
  /// Convert a string to ReactionType
  static ReactionType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'like':
        return ReactionType.like;
      case 'dislike':
        return ReactionType.dislike;
      case 'love':
        return ReactionType.love;
      case 'laugh':
        return ReactionType.laugh;
      case 'wow':
        return ReactionType.wow;
      case 'sad':
        return ReactionType.sad;
      case 'angry':
        return ReactionType.angry;
      default:
        return ReactionType.like;
    }
  }
}

/// Represents a user's reaction to a post
class Reaction {
  final String id;
  final ReactionType type;
  final User user;
  final DateTime createdAt;
  
  const Reaction({
    required this.id,
    required this.type,
    required this.user,
    required this.createdAt,
  });
  
  /// Factory constructor to create a Reaction from JSON
  factory Reaction.fromJson(Map<String, dynamic> json) {
    return Reaction(
      id: json['id'] ?? '',
      type: ReactionTypeExtension.fromString(json['type'] ?? 'like'),
      user: User.fromJson(json['user'] ?? {}),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }
  
  /// Convert a Reaction instance to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.value,
      'user': user.toJson(),
      'createdAt': createdAt.toIso8601String(),
    };
  }
  
  // Create a copy of this Reaction with the given fields replaced
  Reaction copyWith({
    String? id,
    ReactionType? type,
    User? user,
    DateTime? createdAt,
  }) {
    return Reaction(
      id: id ?? this.id,
      type: type ?? this.type,
      user: user ?? this.user,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Static method to generate mock reactions
  static List<Reaction> getMockReactions(String postId) {
    final mockUsers = User.getMockUsers();
    final reactionTypes = ['like', 'heart', 'laugh', 'wow', 'sad', 'angry'];
    
    List<Reaction> mockReactions = [];
    
    for (int i = 0; i < (postId.hashCode % 5) + 1; i++) {
      final userIndex = (postId.hashCode + i) % mockUsers.length;
      final typeIndex = (postId.hashCode + i) % reactionTypes.length;
      
      mockReactions.add(
        Reaction(
          id: '${postId}_reaction_$i',
          type: ReactionTypeExtension.fromString(reactionTypes[typeIndex]),
          user: mockUsers[userIndex],
          createdAt: DateTime.now().subtract(Duration(hours: i + 1)),
        ),
      );
    }
    
    return mockReactions;
  }
} 