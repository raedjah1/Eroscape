import 'package:flutter/foundation.dart';
import 'package:pov/models/creator.dart';
import 'package:pov/models/spectator.dart';

enum SubscriptionType {
  free,
  paid,
}

class Subscription {
  final Spectator spectator;
  final Creator creator;
  final DateTime startDate;
  DateTime? endDate;
  String? stripeSubscriptionId;
  String? stripeSubscriptionItemId;
  final SubscriptionType subscriptionType;

  Subscription({
    required this.spectator,
    required this.creator,
    required this.startDate,
    this.endDate,
    this.stripeSubscriptionId,
    this.stripeSubscriptionItemId,
    required this.subscriptionType,
  });

  // Factory method to create a Subscription object from JSON with error handling
  factory Subscription.fromJson(Map<String, dynamic> json) {
    return Subscription(
      spectator: Spectator.fromJson(json['spectator'] ?? {}),
      // Handle missing spectator
      creator: Creator.fromJson(json['creator'] ?? {}),
      // Handle missing creator
      startDate: DateTime.tryParse(json['start_date'] ?? '') ?? DateTime.now(),
      // Default to current time if invalid
      endDate: json['end_date'] != null
          ? DateTime.tryParse(json['end_date'])
          : null,
      stripeSubscriptionId: json['stripe_subscription_id'],
      // Can be null
      stripeSubscriptionItemId: json['stripe_subscription_item_id'],
      // Can be null
      subscriptionType: SubscriptionType.values.firstWhere(
              (e) =>
          e.toString() == 'SubscriptionType.${json['subscription_type']}',
          orElse: () => SubscriptionType.free // Default to 'free' if not found
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'spectator': spectator.toJson(),
      'creator': creator.toJson(),
      'start_date': startDate.toIso8601String(),
      if (endDate != null) 'end_date': endDate?.toIso8601String(),
      // Include only if not null
      if (stripeSubscriptionId !=
          null) 'stripe_subscription_id': stripeSubscriptionId,
      if (stripeSubscriptionItemId !=
          null) 'stripe_subscription_item_id': stripeSubscriptionItemId,
      'subscription_type': subscriptionType
          .toString()
          .split('.')
          .last,
      // Convert enum to string
    };
  }
}
