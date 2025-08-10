import 'package:cloud_firestore/cloud_firestore.dart';

class User {
  final String uid;
  final String username;
  final String? bio;

  User({
    required this.uid,
    required this.username,
    this.bio,
  });

  // Factory method to create a User object from Firestore document
  factory User.fromDocument(DocumentSnapshot doc) {
    return User(
      uid: doc['uid'],
      username: doc['username'],
      bio: doc['bio'],
    );
  }

  // Method to create a User object from a map
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      uid: map['uid'],
      username: map['username'],
      bio: map['bio'], // Make sure the map contains 'bio' if it's present
    );
  }

  // Optionally, if you need a map to pass into Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'username': username,
      'bio': bio,
    };
  }
}
