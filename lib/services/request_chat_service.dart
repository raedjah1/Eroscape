import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pov/models/chat_message.dart';
import 'package:pov/models/vision_request.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pov/services/api/vision_service.dart';
import 'package:pov/services/api/api_integration_service.dart';

class RequestChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _chatSubscription;
  VisionRequest? _currentRequest;
  final int _pageSize = 25;
  DocumentSnapshot? _lastDocument;
  bool _hasMoreMessages = true;
  bool _isLoadingMessages = false;

  // Stream controller for new messages
  final _messagesController = StreamController<List<ChatMessage>>.broadcast();
  Stream<List<ChatMessage>> get messagesStream => _messagesController.stream;

  Future<Map<String, dynamic>> checkAuthentication() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final userId = prefs.getInt('user_id');
      final username = prefs.getString('username');

      if (token == null || token.isEmpty) {
        return {
          'isAuthenticated': false,
          'error': 'Authentication token is missing'
        };
      }

      if (userId == null) {
        return {
          'isAuthenticated': false,
          'error': 'User ID is missing'
        };
      }

      if (username == null || username.isEmpty) {
        return {
          'isAuthenticated': false,
          'error': 'Username is missing'
        };
      }

      return {
        'isAuthenticated': true,
        'userId': userId,
        'username': username,
        'token': token
      };
    } catch (e) {
      return {
        'isAuthenticated': false,
        'error': 'Failed to check authentication: $e'
      };
    }
  }

  void initializeChat(VisionRequest request) {
    _currentRequest = request;
    _lastDocument = null;
    _hasMoreMessages = true;
    _loadInitialMessages();
    _listenForNewMessages();
  }

  Future<void> _loadInitialMessages() async {
    if (_isLoadingMessages || !_hasMoreMessages) return;
    _isLoadingMessages = true;

    try {
      final authStatus = await checkAuthentication();
      if (!authStatus['isAuthenticated']) {
        throw Exception(authStatus['error']);
      }

      final query = _firestore
          .collection('vision_requests')
          .doc(_currentRequest!.id.toString())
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

      _messagesController.add(messages);
    } catch (e) {
      print('Error loading initial messages: $e');
      _messagesController.add([]);
    } finally {
      _isLoadingMessages = false;
    }
  }

  Future<void> loadMoreMessages() async {
    if (_isLoadingMessages || !_hasMoreMessages || _lastDocument == null) return;
    _isLoadingMessages = true;

    try {
      final authStatus = await checkAuthentication();
      if (!authStatus['isAuthenticated']) {
        throw Exception(authStatus['error']);
      }

      final query = _firestore
          .collection('vision_requests')
          .doc(_currentRequest!.id.toString())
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
        .collection('vision_requests')
        .doc(_currentRequest!.id.toString())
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

  Future<Map<String, dynamic>> sendMessage(String message) async {
    try {
      final authStatus = await checkAuthentication();
      if (!authStatus['isAuthenticated']) {
        return {
          'success': false,
          'error': authStatus['error']
        };
      }

      final prefs = await SharedPreferences.getInstance();
      final profilePicUrl = prefs.getString('profile_picture_url');
      final isVerified = prefs.getBool('is_verified') ?? false;

      await _firestore
          .collection('vision_requests')
          .doc(_currentRequest!.id.toString())
          .collection('chat')
          .add({
        'userId': authStatus['userId'],
        'username': authStatus['username'],
        'message': message,
        'profile_picture_url': profilePicUrl ?? '',
        'is_verified': isVerified,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Send notification after successfully adding message to Firestore
      final visionService = VisionService(APIIntegrationService());
      visionService.sendRequestChatNotification(_currentRequest!.id, message);

      return {'success': true};
    } catch (e) {
      print('Error sending message: $e');
      return {
        'success': false,
        'error': 'Failed to send message: ${e.toString()}'
      };
    }
  }

  void dispose() {
    _chatSubscription?.cancel();
    _messagesController.close();
  }
}
