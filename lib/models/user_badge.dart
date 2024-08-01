enum BadgeType {
  Comment,
  SuperFan,
  Supporter,
  EarlyBird,
  CommentKing,
  TopSupporter,
}

class UserBadge {
  final String name;
  final String description;
  final String imageUrl;
  final BadgeType type;
  final bool isLocked;

  UserBadge({
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.type,
    this.isLocked = false,
  });
}