import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a single chat message inside `chats/{chatId}/messages`.
class MessageModel {
  const MessageModel({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;

  /// Creates a [MessageModel] from a Firestore document map.
  factory MessageModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    final rawTimestamp = map['timestamp'];
    DateTime parsedTimestamp;
    if (rawTimestamp is Timestamp) {
      parsedTimestamp = rawTimestamp.toDate();
    } else if (rawTimestamp is DateTime) {
      parsedTimestamp = rawTimestamp;
    } else if (rawTimestamp is String) {
      parsedTimestamp = DateTime.tryParse(rawTimestamp) ?? DateTime.now();
    } else {
      // Server timestamps can briefly be null in local optimistic snapshots.
      parsedTimestamp = DateTime.now();
    }

    return MessageModel(
      id: (map['id'] as String?) ?? docId ?? '',
      senderId: (map['senderId'] as String?) ?? '',
      text: (map['text'] as String?) ?? '',
      timestamp: parsedTimestamp,
    );
  }

  /// Converts this [MessageModel] into a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
