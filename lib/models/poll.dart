import 'package:flutter/foundation.dart';

class PollItem {
  final String text;
  final int votes;
  final double percentage;
  bool selected;

  PollItem({
    required this.text,
    required this.votes,
    required this.percentage,
    this.selected = false,
  });
}

class Poll {
  final int pk;
  final String question;
  final List<PollItem> items;
  final int totalVotes;

  Poll({
    required this.pk,
    required this.question,
    required this.items,
    required this.totalVotes,
  });

  factory Poll.fromJson(Map<String, dynamic> json) {
    List<PollItem> pollItems = (json['items'] as List).map((item) {
      return PollItem(
        text: item['text'],
        votes: item['votes'],
        percentage: item['percentage'],
        selected: item['selected'] ?? false, // Handle the 'selected' field
      );
    }).toList();

    return Poll(
      pk: json['pk'],
      question: json['question'],
      items: pollItems,
      totalVotes: json['totalVotes'],
    );
  }
}
