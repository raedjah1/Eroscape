import 'package:flutter/material.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/user.dart';
import 'package:pov/models/visions.dart';

class VisionRequest {
  final int id;
  final String title;
  final String description;
  final String status;
  final double? budget;
  final DateTime? deadline;
  final DateTime createdAt;
  final User requester;
  final Creator creator;
  final Vision? vision;

  VisionRequest({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    this.budget,
    this.deadline,
    required this.createdAt,
    required this.requester,
    required this.creator,
    this.vision,
  });

  factory VisionRequest.fromJson(Map<String, dynamic> json) {
    return VisionRequest(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      status: json['status'],
      budget: json['budget'] != null ? double.parse(json['budget']) : null,
      deadline: json['deadline'] != null ? DateTime.parse(json['deadline']) : null,
      createdAt: DateTime.parse(json['created_at']),
      requester: User.fromJson(json['requester']),
      creator: Creator.fromJson(json['creator']),
      vision: json['vision'] != null ? Vision.fromJson(json['vision']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'status': status,
      'budget': budget?.toString(),
      'deadline': deadline?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'requester': requester.toJson(),
      'creator': creator.toJson(),
      'vision': vision?.toJson(),
    };
  }

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'accepted':
        return 'Accepted';
      case 'rejected':
        return 'Rejected';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }
}
