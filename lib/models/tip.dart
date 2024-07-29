import 'package:flutter/foundation.dart';
import 'package:pov/models/comment.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/user.dart';

class Tip {
  final double amount;
  final String? message;
  final User user;
  final Creator creator;
  final Comment? comment;

  Tip({
    required this.amount,
    this.message,
    required this.user,
    required this.creator,
    this.comment,
  });

  factory Tip.fromJson(Map<String, dynamic> json) {
    return Tip(
      amount: json['amount'].toDouble(),
      message: json['message'],
      user: User.fromJson(json['user']),
      creator: Creator.fromJson(json['creator']),
      comment: json['comment'] != null ? Comment.fromJson(json['comment']) : null,
    );
  }

  @override
  String toString() {
    return 'Tip of $amount from ${user.username} to ${creator.username}';
  }
}
