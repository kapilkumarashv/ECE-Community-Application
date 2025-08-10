import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/group.dart';
import '../models/User.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const FirebaseOptions web = FirebaseOptions(
  apiKey: '...',
  appId: '...',
  messagingSenderId: '...',
  projectId: '...',
  authDomain: '...',
  storageBucket: '...',
  measurementId: '...',
);

  // Fetches groups the user belongs to, now including all required fields
  Stream<List<Group>> getUserGroups(String userId) {
    return _db
        .collection('groups')
        .where('users', arrayContains: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              return Group(
                id: doc.id,
                name: data['groupName'] ?? '',
                groupProfileImage: data['groupProfileImage'] ?? '',
                about: data['about'] ?? '',
                admins: List<String>.from(data['admins'] ?? []),
                users: List<String>.from(data['users'] ?? []),
                createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(), // ✅ FIXED
                createdBy: data['createdBy'] ?? '',
                lastMessage: data['lastMessage'] as Map<String, dynamic>?,
                messageCount: data['messageCount'] ?? 0,
                isPublic: data['isPublic'] ?? false,
                mutedUsers: List<String>.from(data['mutedUsers'] ?? []),
                pinnedMessages: List<String>.from(data['pinnedMessages'] ?? []),
                inviteLink: data['inviteLink'] ?? '',
                disappearingMessages:
                    data['disappearingMessages'] as Map<String, dynamic>?,
              );
            }).toList());
  }

  // Fetches all users from the 'users' collection
  Future<List<User>> getAllUsers() async {
    QuerySnapshot snapshot = await _db.collection('users').get();
    return snapshot.docs
        .map((doc) => User.fromMap(doc.data() as Map<String, dynamic>))
        .toList();
  }

  // Creates a new group with all required fields
  Future<void> createGroup({
    required String groupName,
    required String about,
    required String groupLeader,
    required List<User> selectedUsers,
    String? groupProfileImage,
    bool isPublic = false,
  }) async {
    DocumentReference groupRef = _db.collection('groups').doc();

    // Prepare users and admins list
    List<String> users = selectedUsers.map((user) => user.uid).toList();
    users.insert(0, groupLeader); // Add group leader to the users list

    List<String> admins = [groupLeader]; // Leader is admin by default

    // Save group details in Firestore
    await groupRef.set({
      'groupName': groupName,
      'groupProfileImage': groupProfileImage ?? '',
      'about': about,
      'admins': admins,
      'users': users,
      'createdAt': Timestamp.now(), // ✅ FIXED
      'createdBy': groupLeader,
      'lastMessage': null,
      'messageCount': 0,
      'isPublic': isPublic,
      'mutedUsers': [],
      'pinnedMessages': [],
      'inviteLink': '',
      'disappearingMessages': null,
    });

    // Create a chat document for the new group
    await _db.collection('group_chat').doc(groupRef.id).set({
      'groupId': groupRef.id,
      'messages': [],
      'members': users,
    });
  }

  // Fetches messages for a specific group
  Stream<List<Map<String, dynamic>>> getGroupMessages(String groupId) {
    return _db
        .collection('group_chat')
        .doc(groupId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => doc.data()).toList());
  }

  // Adds a new message to a specific group chat
  Future<void> sendMessage(
      String groupId, String senderId, String message) async {
    DocumentReference chatRef = _db
        .collection('group_chat')
        .doc(groupId)
        .collection('messages')
        .doc();

    await chatRef.set({
      'senderId': senderId,
      'message': message,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}
