import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pov/models/chat_message.dart';
import 'package:pov/models/visions.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LiveChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _chatSubscription;
  Vision? _currentVision;
  final int _pageSize = 25;
  DocumentSnapshot? _lastDocument;
  bool _hasMoreMessages = true;
  bool _isLoadingMessages = false;

  // Stream controller for new messages
  final _messagesController = StreamController<List<ChatMessage>>.broadcast();
  Stream<List<ChatMessage>> get messagesStream => _messagesController.stream;

  void initializeChat(Vision vision) {
    _currentVision = vision;
    _lastDocument = null;
    _hasMoreMessages = true;
    _loadInitialMessages();
    _listenForNewMessages();
  }

  Future<void> _loadInitialMessages() async {
    if (_isLoadingMessages || !_hasMoreMessages) return;
    _isLoadingMessages = true;

    try {
      final query = _firestore
          .collection('visions')
          .doc(_currentVision!.pk.toString())
          .collection('chat')
          .orderBy('timestamp', descending: true)
          .limit(_pageSize);

      final snapshot = await query.get();
      final messages = snapshot.docs
          .map((doc) => ChatMessage.fromFirestore(doc))
          .toList();

      if (snapshot.docs.isEmpty) {
        _hasMoreMessages = false;
      } else {
        _lastDocument = snapshot.docs.last;
      }

      // Always emit messages, even if empty
      _messagesController.add(messages);
    } catch (e) {
      print('Error loading initial messages: $e');
      // Emit empty list on error to stop loading state
      _messagesController.add([]);
    } finally {
      _isLoadingMessages = false;
    }
  }

  Future<void> loadMoreMessages() async {
    if (_isLoadingMessages || !_hasMoreMessages || _lastDocument == null) return;
    _isLoadingMessages = true;

    try {
      final query = _firestore
          .collection('visions')
          .doc(_currentVision!.pk.toString())
          .collection('chat')
          .orderBy('timestamp', descending: true)
          .startAfterDocument(_lastDocument!)
          .limit(_pageSize);

      final snapshot = await query.get();
      if (snapshot.docs.isEmpty) {
        _hasMoreMessages = false;
        return;
      }

      _lastDocument = snapshot.docs.last;
      final messages = snapshot.docs
          .map((doc) => ChatMessage.fromFirestore(doc))
          .toList();

      _messagesController.add(messages);
    } catch (e) {
      print('Error loading more messages: $e');
    } finally {
      _isLoadingMessages = false;
    }
  }

  void _listenForNewMessages() {
    _chatSubscription?.cancel();

    final currentTimestamp = Timestamp.now();
    _chatSubscription = _firestore
        .collection('visions')
        .doc(_currentVision!.pk.toString())
        .collection('chat')
        .orderBy('timestamp', descending: true)
        .where('timestamp', isGreaterThanOrEqualTo: currentTimestamp)
        .snapshots()
        .listen((snapshot) {
      final newMessages = snapshot.docChanges
          .where((change) => change.type == DocumentChangeType.added)
          .map((change) => ChatMessage.fromFirestore(change.doc))
          .toList();

      if (newMessages.isNotEmpty) {
        _messagesController.add(newMessages);
      }
    });
  }

  Future<void> sendMessage(String message) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      final username = prefs.getString('username');
      final profilePicUrl = prefs.getString('profile_picture_url');
      final isVerified = prefs.getBool('is_verified') ?? false;

      if (userId == null || username == null) {
        throw Exception('User not authenticated');
      }

      // Check if user is banned before sending message
      final isBanned = await isUserBanned(userId);
      if (isBanned) {
        throw Exception('You have been banned from this chat');
      }

      await _firestore
          .collection('visions')
          .doc(_currentVision!.pk.toString())
          .collection('chat')
          .add({
        'userId': userId,
        'username': username,
        'message': message,
        'profile_picture_url': profilePicUrl ?? '',
        'is_verified': isVerified,
        'timestamp': FieldValue.serverTimestamp(),
        'is_tip': false,
        'tip_amount': null,
      });
    } catch (e) {
      print('Error sending message: $e');
      rethrow;
    }
  }

  Future<void> sendTipMessage({
    required int userId,
    required String username,
    required String message,
    required String profilePicUrl,
    required bool isVerified,
    required double amount,
  }) async {
    try {
      await _firestore
          .collection('visions')
          .doc(_currentVision!.pk.toString())
          .collection('chat')
          .add({
        'userId': userId,
        'username': username,
        'message': message,
        'profile_picture_url': profilePicUrl,
        'is_verified': isVerified,
        'timestamp': FieldValue.serverTimestamp(),
        'is_tip': true,
        'tip_amount': amount,
      });
    } catch (e) {
      print('Error sending tip message: $e');
      rethrow;
    }
  }

  Stream<List<ChatMessage>> getTipMessages() {
    return _firestore
        .collection('visions')
        .doc(_currentVision!.pk.toString())
        .collection('chat')
        .where('is_tip', isEqualTo: true)
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatMessage.fromFirestore(doc))
            .toList());
  }

  Future<void> banUser(int userId) async {
    try {
      await _firestore
          .collection('visions')
          .doc(_currentVision!.pk.toString())
          .collection('banned_users')
          .doc(userId.toString())
          .set({
        'userId': userId,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error banning user: $e');
      rethrow;
    }
  }

  Future<bool> isUserBanned(int userId) async {
    try {
      final doc = await _firestore
          .collection('visions')
          .doc(_currentVision!.pk.toString())
          .collection('banned_users')
          .doc(userId.toString())
          .get();
      return doc.exists;
    } catch (e) {
      print('Error checking if user is banned: $e');
      return false;
    }
  }

  void dispose() {
    _chatSubscription?.cancel();
    _messagesController.close();
  }
} 