import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:realtime_chat_app/models/message_model.dart';
import 'package:realtime_chat_app/models/user_model.dart';
import 'package:realtime_chat_app/utils/formatters.dart';
import 'package:realtime_chat_app/utils/validators.dart';

void main() {
  group('Validators', () {
    test('validates email format', () {
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
      expect(Validators.validateEmail('alex@example.com'), isNull);
    });

    test('validates password length and confirmation', () {
      expect(Validators.validatePassword('12345'), isNotNull);
      expect(Validators.validatePassword('123456'), isNull);
      expect(
        Validators.validateConfirmPassword('different', '123456'),
        isNotNull,
      );
      expect(Validators.validateConfirmPassword('123456', '123456'), isNull);
    });
  });

  group('Models', () {
    test('UserModel serializes and derives initials', () {
      final created = DateTime(2026, 12, 28, 10, 30);
      final user = UserModel(
        uid: 'uid_1',
        displayName: 'Alex Morgan',
        email: 'alex@example.com',
        bio: 'Flutter dev',
        createdAt: created,
      );

      final map = user.toMap();
      expect(map['uid'], 'uid_1');
      expect(map['createdAt'], isA<Timestamp>());

      final restored = UserModel.fromMap(map);
      expect(restored.uid, 'uid_1');
      expect(restored.displayName, 'Alex Morgan');
      expect(restored.initials, 'AM');
    });

    test('MessageModel serializes and deserializes cleanly', () {
      final sentAt = DateTime(2026, 12, 28, 14, 15);
      final msg = MessageModel(
        id: 'msg_1',
        senderId: 'uid_1',
        text: 'Hello there!',
        timestamp: sentAt,
      );

      final restored = MessageModel.fromMap(msg.toMap(), 'msg_1');
      expect(restored.id, 'msg_1');
      expect(restored.senderId, 'uid_1');
      expect(restored.text, 'Hello there!');
      expect(restored.timestamp, sentAt);
    });
  });

  group('Formatters', () {
    test('formats message time using intl', () {
      final dt = DateTime(2026, 12, 28, 16, 5);
      expect(Formatters.formatMessageTime(dt), '4:05 PM');
    });
  });
}
