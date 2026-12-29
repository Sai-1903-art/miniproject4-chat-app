import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an application user stored in the `users` Firestore collection.
class UserModel {
  const UserModel({
    required this.uid,
    required this.displayName,
    required this.email,
    this.bio = '',
    required this.createdAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final String bio;
  final DateTime createdAt;

  /// Creates a [UserModel] from a Firestore document map.
  factory UserModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    final rawCreatedAt = map['createdAt'];
    DateTime parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    return UserModel(
      uid: (map['uid'] as String?) ?? docId ?? '',
      displayName: (map['displayName'] as String?)?.trim().isNotEmpty == true
          ? (map['displayName'] as String).trim()
          : 'Anonymous User',
      email: (map['email'] as String?) ?? '',
      bio: (map['bio'] as String?) ?? '',
      createdAt: parsedCreatedAt,
    );
  }

  /// Converts this [UserModel] into a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'displayName': displayName,
      'email': email,
      'bio': bio,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Returns a copy of this user with the given fields updated.
  UserModel copyWith({
    String? uid,
    String? displayName,
    String? email,
    String? bio,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      bio: bio ?? this.bio,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Derives 1-2 uppercase initials from [displayName] or [email] for avatars.
  String get initials {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      return email.isNotEmpty ? email[0].toUpperCase() : '?';
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
