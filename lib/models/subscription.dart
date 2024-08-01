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

  factory Subscription.fromJson(Map<String, dynamic> json) {
    return Subscription(
      spectator: Spectator.fromJson(json['spectator']),
      creator: Creator.fromJson(json['creator']),
      startDate: DateTime.parse(json['start_date']),
      endDate: json['end_date'] != null ? DateTime.parse(json['end_date']) : null,
      stripeSubscriptionId: json['stripe_subscription_id'],
      stripeSubscriptionItemId: json['stripe_subscription_item_id'],
      subscriptionType: SubscriptionType.values.firstWhere((e) => e.toString() == 'SubscriptionType.${json['subscription_type']}'),
    );
  }
}