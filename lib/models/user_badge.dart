enum BadgeType {
  Comment,
  SuperFan,
  Supporter,
  EarlyBird,
  CommentKing,
  TopSupporter,
}

class UserBadge {
  final int id;
  final String name;
  final String description;
  final String imageUrl;
  final BadgeType type;
  final bool isLocked;
  final DateTime? earnedDate;

  UserBadge({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.type,
    required this.isLocked,
    this.earnedDate,
  });

  factory UserBadge.fromJson(Map<String, dynamic> json) {
    return UserBadge(
      id: json['id'],
      name: json['badge']['name'],
      description: json['badge']['description'],
      imageUrl: json['badge']['image_url'],
      type: BadgeType.values.firstWhere(
        (e) => e.toString().split('.').last.toLowerCase() == json['badge']['badge_type'].toLowerCase(),
        orElse: () => BadgeType.Comment, // Default value if not found
      ),
      isLocked: json['badge']['is_locked'],
      earnedDate: json['earned_date'] != null ? DateTime.parse(json['earned_date']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'badge': {
        'name': name,
        'description': description,
        'image_url': imageUrl,
        'badge_type': type.toString().split('.').last.toLowerCase(),
        'is_locked': isLocked,
      },
      'earned_date': earnedDate?.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'UserBadge(id: $id, name: $name, type: $type, isLocked: $isLocked, earnedDate: $earnedDate)';
  }
}