import 'package:flutter/foundation.dart';

class PollItem {
  final String text;
  final int votes;
  final double percentage;

  PollItem({
    required this.text,
    required this.votes,
    required this.percentage,
  });
}

class Poll {
  final String question;
  final List<PollItem> items;
  final int totalVotes;

  Poll({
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
      );
    }).toList();

    return Poll(
      question: json['question'],
      items: pollItems,
      totalVotes: json['totalVotes'],
    );
  }
}