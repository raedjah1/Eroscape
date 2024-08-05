import 'package:flutter/material.dart';

enum CardType { visa, mastercard, other }

class UserPaymentMethod {
  final String id; 
  final String lastFourDigits;
  final String name;
  final CardType cardType;
  final bool isSelected;

  UserPaymentMethod({
    required this.id,
    required this.lastFourDigits,
    required this.name,
    required this.cardType,
    this.isSelected = false,
  });

  IconData get cardIcon {
    switch (cardType) {
      case CardType.visa:
        return Icons.credit_card; // Replace with your Visa icon
      case CardType.mastercard:
        return Icons.credit_card; // Replace with your Mastercard icon
      case CardType.other:
        return Icons.credit_card;
    }
  }

  Color get cardColor {
    switch (cardType) {
      case CardType.visa:
        return const Color(0xFF9ccc65); // Light green color from your theme
      case CardType.mastercard:
        return const Color(0xFF424242); // Dark color from your theme
      case CardType.other:
        return Colors.grey;
    }
  }
}