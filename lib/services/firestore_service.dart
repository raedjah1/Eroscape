import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pov/models/poll.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createPoll(Poll poll) async {
    await _firestore.collection('active_polls').doc(poll.pk.toString()).set({
      'poll_id': poll.pk,
      'question': poll.question,
      'items': poll.items.map((item) => {
        'text': item.text,
        'votes': 0,
      }).toList(),
      'total_votes': 0,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Stream<Poll> getPollStream(int pollId) {
    return _firestore
        .collection('active_polls')
        .doc(pollId.toString())
        .snapshots()
        .map((snapshot) {
      final data = snapshot.data() as Map<String, dynamic>;
      return Poll(
        pk: data['poll_id'],
        question: data['question'],
        items: (data['items'] as List).map((item) => PollItem(
          text: item['text'],
          votes: item['votes'],
          percentage: (item['votes'] / data['total_votes'] * 100).round(), selected: false,
        )).toList(),
        totalVotes: data['total_votes'],
      );
    });
  }

  Future<void> submitVote(int pollId, int pollItemId) async {
    final pollRef = _firestore.collection('active_polls').doc(pollId.toString());
    
    await _firestore.runTransaction((transaction) async {
      final pollSnapshot = await transaction.get(pollRef);
      final pollData = pollSnapshot.data() as Map<String, dynamic>;
      final items = List<Map<String, dynamic>>.from(pollData['items']);
      final totalVotes = pollData['total_votes'] + 1;

      for (var item in items) {
        if (item['id'] == pollItemId) {
          item['votes'] += 1;
        }
        item['percentage'] = (item['votes'] / totalVotes * 100).round();
      }

      transaction.update(pollRef, {
        'items': items,
        'total_votes': totalVotes,
      });
    });
  }
}