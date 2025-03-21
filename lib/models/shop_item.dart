import 'package:flutter/foundation.dart';

enum ItemType {
  all,
  digital,
  physical,
  service,
}

class ShopItem {
  final String id;
  final String name;
  final String description;
  final double price;
  final ItemType type;
  final String? imageUrl;
  final String creatorId;
  final DateTime createdAt;
  final bool isAvailable;
  final Map<String, dynamic>? metadata;

  ShopItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.type,
    required this.creatorId,
    this.imageUrl,
    DateTime? createdAt,
    this.isAvailable = true,
    this.metadata,
  }) : createdAt = createdAt ?? DateTime.now();

  factory ShopItem.fromJson(Map<String, dynamic> json) {
    return ShopItem(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      price: (json['price'] as num).toDouble(),
      type: ItemType.values.firstWhere(
        (e) => e.toString() == 'ItemType.${json['type']}',
        orElse: () => ItemType.digital,
      ),
      creatorId: json['creator_id'] as String,
      imageUrl: json['image_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      isAvailable: json['is_available'] as bool? ?? true,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'type': type.toString().split('.').last,
      'creator_id': creatorId,
      'image_url': imageUrl,
      'created_at': createdAt.toIso8601String(),
      'is_available': isAvailable,
      'metadata': metadata,
    };
  }

  ShopItem copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    ItemType? type,
    String? creatorId,
    String? imageUrl,
    DateTime? createdAt,
    bool? isAvailable,
    Map<String, dynamic>? metadata,
  }) {
    return ShopItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      type: type ?? this.type,
      creatorId: creatorId ?? this.creatorId,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      isAvailable: isAvailable ?? this.isAvailable,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
  
    return other is ShopItem &&
      other.id == id &&
      other.name == name &&
      other.description == description &&
      other.price == price &&
      other.type == type &&
      other.creatorId == creatorId &&
      other.imageUrl == imageUrl &&
      other.createdAt == createdAt &&
      other.isAvailable == isAvailable &&
      mapEquals(other.metadata, metadata);
  }

  @override
  int get hashCode {
    return id.hashCode ^
      name.hashCode ^
      description.hashCode ^
      price.hashCode ^
      type.hashCode ^
      creatorId.hashCode ^
      imageUrl.hashCode ^
      createdAt.hashCode ^
      isAvailable.hashCode ^
      metadata.hashCode;
  }
} 