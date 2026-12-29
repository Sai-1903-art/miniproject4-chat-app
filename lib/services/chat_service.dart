import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/message_model.dart';
import '../models/user_model.dart';

/// Metadata summary for a 1-on-1 chat room stored in `chats/{chatId}`.
class ChatSummary {
  const ChatSummary({
    required this.chatId,
    required this.participants,
    required this.lastMessage,
    this.lastMessageTime,
    this.lastSenderId,
  });

  final String chatId;
  final List<String> participants;
  final String lastMessage;
  final DateTime? lastMessageTime;
  final String? lastSenderId;

  factory ChatSummary.fromMap(Map<String, dynamic> map, String docId) {
    final rawTime = map['lastMessageTime'];
    DateTime? parsedTime;
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate();
    } else if (rawTime is DateTime) {
      parsedTime = rawTime;
    }

    final rawParticipants = map['participants'];
    final participants = rawParticipants is Iterable
        ? rawParticipants.map((e) => e.toString()).toList()
        : <String>[];

    return ChatSummary(
      chatId: docId,
      participants: participants,
      lastMessage: (map['lastMessage'] as String?) ?? '',
      lastMessageTime: parsedTime,
      lastSenderId: map['lastSenderId'] as String?,
    );
  }

  /// Returns the other participant's UID in a 1-on-1 chat.
  String peerId(String currentUid) {
    return participants.firstWhere(
      (id) => id != currentUid,
      orElse: () => currentUid,
    );
  }
}

/// Manages real-time user discovery, 1-on-1 chat rooms, and message streams.
class ChatService {
  ChatService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _chatsRef =>
      _firestore.collection('chats');

  /// Generates a deterministic 1-on-1 chat room ID for two user UIDs.
  String getChatRoomId(String uidA, String uidB) {
    final sortedIds = [uidA, uidB]..sort();
    return sortedIds.join('_');
  }

  /// Streams all registered users excluding [currentUid].
  Stream<List<UserModel>> getUsersStream(String currentUid) {
    return _usersRef.orderBy('displayName').snapshots().map((snapshot) {
      return snapshot.docs
          .where((doc) => doc.id != currentUid)
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  /// Sends a text message to `chats/{chatId}/messages` and updates room metadata.
  Future<void> sendMessage(
    String chatId,
    String senderId,
    String text, {
    List<String>? participants,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }

    final chatDocRef = _chatsRef.doc(chatId);
    final messageDocRef = chatDocRef.collection('messages').doc();
    final roomParticipants = participants ?? chatId.split('_');

    final batch = _firestore.batch();
    batch.set(messageDocRef, {
      'id': messageDocRef.id,
      'senderId': senderId,
      'text': trimmed,
      'timestamp': FieldValue.serverTimestamp(),
    });
    batch.set(
      chatDocRef,
      {
        'participants': roomParticipants,
        'lastMessage': trimmed,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderId': senderId,
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  /// Streams all messages in `chats/{chatId}/messages` ordered chronologically.
  Stream<List<MessageModel>> getMessagesStream(String chatId) {
    return _chatsRef
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => MessageModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  /// Streams recent 1-on-1 chats for [currentUid], newest first.
  Stream<List<ChatSummary>> getRecentChatsStream(String currentUid) {
    return _chatsRef
        .where('participants', arrayContains: currentUid)
        .snapshots()
        .map((snapshot) {
      final summaries = snapshot.docs
          .map((doc) => ChatSummary.fromMap(doc.data(), doc.id))
          .toList();

      // Sort client-side to avoid requiring a manual Firestore composite index.
      summaries.sort((a, b) {
        final timeA = a.lastMessageTime;
        final timeB = b.lastMessageTime;
        if (timeA == null && timeB == null) return 0;
        if (timeA == null) return 1;
        if (timeB == null) return -1;
        return timeB.compareTo(timeA);
      });

      return summaries;
    });
  }
}
