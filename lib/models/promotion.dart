import 'package:flutter/material.dart';

enum PromotionType {
  discount,
  freeTrial
}

enum RedemptionLimit {
  five(5),
  fifty(50),
  fiveHundred(500),
  fiveThousand(5000),
  fiftyThousand(50000),
  fiveHundredThousand(500000),
  unlimited(-1);

  final int value;
  const RedemptionLimit(this.value);
}

class Promotion {
  final PromotionType type;
  final double amount; // Percentage for discount, days for free trial
  final DateTime startDate;
  final DateTime endDate;
  final RedemptionLimit redemptionLimit;

  Promotion({
    required this.type,
    required this.amount,
    required this.startDate,
    required this.endDate,
    required this.redemptionLimit,
  });

  factory Promotion.fromJson(Map<String, dynamic> json) {
    return Promotion(
      type: PromotionType.values.firstWhere((e) => e.toString() == 'PromotionType.${json['type']}'),
      amount: json['amount'],
      startDate: DateTime.parse(json['startDate']),
      endDate: DateTime.parse(json['endDate']),
      redemptionLimit: RedemptionLimit.values.firstWhere((e) => e.value == json['redemptionLimit']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.toString().split('.').last,
      'amount': amount,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'redemptionLimit': redemptionLimit.value,
    };
  }
}