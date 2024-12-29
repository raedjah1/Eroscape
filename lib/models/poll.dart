class Poll {
  final int pk;
  final String question;
  final int totalVotes;
  final List<PollItem> items;
  final DateTime? expiresAt;

  Poll({
    required this.pk,
    required this.question,
    required this.totalVotes,
    required this.items,
    this.expiresAt,
  });

  factory Poll.fromJson(Map<String, dynamic> json) {
    return Poll(
      pk: json['pk'] as int,
      question: json['question'] as String,
      totalVotes: json['total_votes'] as int,
      items: (json['items'] as List<dynamic>)
          .map((item) => PollItem.fromJson(item))
          .toList(),
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'question': question,
      'total_votes': totalVotes,
      'items': items.map((item) => item.toJson()).toList(),
      'expires_at': expiresAt?.toIso8601String(),
    };
  }
}

class PollItem {
  final String text;
  final double percentage;
  final bool selected;
  final int votes;

  PollItem({
    required this.text,
    required this.percentage,
    required this.selected,
    required this.votes,
  });

  factory PollItem.fromJson(Map<String, dynamic> json) {
    return PollItem(
      text: json['text'] as String,
      percentage: (json['percentage'] as num).toDouble(),
      selected: json['selected'] as bool,
      votes: json['votes'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'percentage': percentage,
      'selected': selected,
      'votes': votes,
    };
  }
}
