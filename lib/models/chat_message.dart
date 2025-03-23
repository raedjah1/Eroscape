import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final int userId;
  final String username;
  final String message;
  final String profilePictureUrl;
  final bool isVerified;
  final Timestamp timestamp;
  final bool isTip;
  final double? tipAmount;

  ChatMessage({
    required this.userId,
    required this.username,
    required this.message,
    required this.profilePictureUrl,
    required this.isVerified,
    required this.timestamp,
    this.isTip = false,
    this.tipAmount,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      userId: data['userId'] ?? 0,
      username: data['username'] ?? '',
      message: data['message'] ?? '',
      profilePictureUrl: data['profile_picture_url'] ?? '',
      isVerified: data['is_verified'] ?? false,
      timestamp: data['timestamp'] ?? Timestamp.now(),
      isTip: data['is_tip'] ?? false,
      tipAmount: (data['tip_amount'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'username': username,
      'message': message,
      'profile_picture_url': profilePictureUrl,
      'is_verified': isVerified,
      'timestamp': timestamp,
      'is_tip': isTip,
      'tip_amount': tipAmount,
    };
  }

  factory ChatMessage.fromTip({
    required int userId,
    required String username,
    required String message,
    required String profilePictureUrl,
    required bool isVerified,
    required double amount,
  }) {
    return ChatMessage(
      userId: userId,
      username: username,
      message: message,
      profilePictureUrl: profilePictureUrl,
      isVerified: isVerified,
      timestamp: Timestamp.now(),
      isTip: true,
      tipAmount: amount,
    );
  }
} 