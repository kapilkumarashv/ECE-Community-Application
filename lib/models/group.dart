import 'package:cloud_firestore/cloud_firestore.dart';

class Group {
  final String id;
  final String name;
  final String groupProfileImage;
  final String about;
  final List<String> admins;
  final List<String> users;
  final Timestamp createdAt;  // ✅ Keep as Firestore Timestamp
  final String createdBy;
  final Map<String, dynamic>? lastMessage;
  final int messageCount;
  final bool isPublic;
  final List<String> mutedUsers;
  final List<String> pinnedMessages;
  final String inviteLink;
  final Map<String, dynamic>? disappearingMessages;

  Group({
    required this.id,
    required this.name,
    required this.groupProfileImage,
    required this.about,
    required this.admins,
    required this.users,
    required this.createdAt,
    required this.createdBy,
    this.lastMessage,
    required this.messageCount,
    required this.isPublic,
    required this.mutedUsers,
    required this.pinnedMessages,
    required this.inviteLink,
    this.disappearingMessages,
  });

  // ✅ Convert Firestore document into a Group object
  factory Group.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return Group(
      id: doc.id,
      name: data['groupName'] as String? ?? 'Unnamed Group',
      groupProfileImage: data['groupProfileImage'] as String? ?? '',
      about: data['about'] as String? ?? '',
      admins: List<String>.from(data['admins'] ?? []),
      users: List<String>.from(data['users'] ?? []),
      createdAt: data['createdAt'] != null
          ? data['createdAt'] as Timestamp  // ✅ Correct way to handle Firestore Timestamp
          : Timestamp.now(),
      createdBy: data['createdBy'] as String? ?? '',
      lastMessage: data['lastMessage'] as Map<String, dynamic>?,
      messageCount: data['messageCount'] as int? ?? 0,
      isPublic: data['isPublic'] as bool? ?? false,
      mutedUsers: List<String>.from(data['mutedUsers'] ?? []),
      pinnedMessages: List<String>.from(data['pinnedMessages'] ?? []),
      inviteLink: data['inviteLink'] as String? ?? '',
      disappearingMessages: data['disappearingMessages'] as Map<String, dynamic>?,
    );
  }

  // ✅ Convert Group object into Firestore-compatible format
  Map<String, dynamic> toFirestore() {
    return {
      'groupName': name,
      'groupProfileImage': groupProfileImage,
      'about': about,
      'admins': admins,
      'users': users,
      'createdAt': createdAt,  // ✅ Keep it as Firestore Timestamp
      'createdBy': createdBy,
      'lastMessage': lastMessage,
      'messageCount': messageCount,
      'isPublic': isPublic,
      'mutedUsers': mutedUsers,
      'pinnedMessages': pinnedMessages,
      'inviteLink': inviteLink,
      'disappearingMessages': disappearingMessages,
    };
  }
}
