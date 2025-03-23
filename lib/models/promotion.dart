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

  static RedemptionLimit fromValue(int value) {
    return RedemptionLimit.values.firstWhere(
      (e) => e.value == value,
      orElse: () => RedemptionLimit.unlimited,
    );
  }
}

class Promotion {
  final int pk;
  final PromotionType type;
  final double amount; // Percentage for discount, days for free trial
  final DateTime startDate;
  final DateTime endDate;
  final RedemptionLimit redemptionLimit;
  final int redemptionCount;
  final bool isActive;
  final DateTime createdAt;

  Promotion({
    required this.pk,
    required this.type,
    required this.amount,
    required this.startDate,
    required this.endDate,
    required this.redemptionLimit,
    required this.redemptionCount,
    required this.isActive,
    required this.createdAt,
  });

  factory Promotion.fromJson(Map<String, dynamic> json) {
    // Parse promotion type
    PromotionType type;
    if (json['promotion_type'] == 'discount') {
      type = PromotionType.discount;
    } else if (json['promotion_type'] == 'free_trial') {
      type = PromotionType.freeTrial;
    } else {
      type = PromotionType.discount; // default fallback
    }

    // Parse redemption limit
    final redemptionLimitValue = json['redemption_limit'] ?? -1;
    final redemptionLimit = RedemptionLimit.fromValue(redemptionLimitValue);

    return Promotion(
      pk: json['pk'],
      type: type,
      amount: double.parse(json['promotion_amount'].toString()),
      startDate: DateTime.now(), // Since it's not in the response
      endDate: DateTime.parse(json['end_date']),
      redemptionLimit: redemptionLimit,
      redemptionCount: json['redemption_count'] ?? 0,
      isActive: json['is_active'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'promotion_type': type == PromotionType.discount ? 'discount' : 'free_trial',
      'promotion_amount': amount,
      'end_date': endDate.toIso8601String(),
      'redemption_limit': redemptionLimit.value,
      'redemption_count': redemptionCount,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }
}