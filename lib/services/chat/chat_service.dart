import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // Send message
  Future<void> sendMessage(String receiverID, String message) async {
    try {
      final String currentUserID = _auth.currentUser!.uid;
      final String currentUserEmail = _auth.currentUser!.email!;
      final Timestamp timestamp = Timestamp.now();

      // Create a new message
      Message newMessage = Message(
        senderID: currentUserID,
        senderEmail: currentUserEmail,
        receiverID: receiverID,
        message: message,
        timestamp: timestamp,
        seen: false, // Initial value for 'seen'
      );

      // Construct chat room ID for the two users (sorted to ensure uniqueness)
      List<String> ids = [currentUserID, receiverID];
      ids.sort();
      String chatRoomID = ids.join('_');

      // Add new message to database
      await _firestore
          .collection("chat_rooms")
          .doc(chatRoomID)
          .collection("messages")
          .add(newMessage.toMap());

      // Send notification
      await _sendNotification(receiverID, message);
    } catch (e) {
      print('Error sending message: $e');
      rethrow;
    }
  }

  Future<void> _sendNotification(String receiverID, String message) async {
    try {
      // Fetch FCM token of the receiver
      DocumentSnapshot userDoc = await _firestore.collection("Users").doc(receiverID).get();
      String? fcmToken = userDoc.get('fcmToken');

      if (fcmToken != null) {
        // Prepare the notification payload using the new FCM v1 API format
        final Map<String, dynamic> notification = {
          "message": {
            "token": fcmToken,
            "notification": {
              "title": "New Message",
              "body": message,
            },
            "data": {
              "click_action": "FLUTTER_NOTIFICATION_CLICK",
            },
          },
        };

        // Send the notification using Firebase Cloud Messaging HTTP v1 API
        final response = await http.post(
          Uri.parse('https://fcm.googleapis.com/v1/projects/chatapp-44434/messages:send'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer YOUR_SERVER_KEY', // Replace with your actual server key
          },
          body: jsonEncode(notification),
        );

        if (response.statusCode == 200) {
          print('Notification sent successfully.');
        } else {
          print('Error sending notification: ${response.statusCode} - ${response.body}');
        }
      } else {
        print('FCM token not found for receiver ID: $receiverID');
      }
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  Stream<List<Map<String, dynamic>>> getUsersStream() {
    return _firestore.collection("Users").snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        // Convert each user document to a map
        final user = doc.data();
        return user;
      }).toList();
    });
  }

  // Get messages
  Stream<QuerySnapshot> getMessages(String userID, String otherUserID) {
    // Construct a chatroom ID for the two users
    List<String> ids = [userID, otherUserID];
    ids.sort();
    String chatRoomID = ids.join('_');

    return _firestore
        .collection("chat_rooms")
        .doc(chatRoomID)
        .collection("messages")
        .orderBy("timestamp", descending: false)
        .snapshots();
  }

  // Mark message as seen
  Future<void> markMessageAsSeen(String messageId) async {
    try {
      await _firestore
          .collection('chat_rooms')
          .doc(messageId)
          .update({'seen': true});
    } catch (e) {
      print('Error marking message as seen: $e');
      rethrow;
    }
  }

  // Delete message
  Future<void> deleteMessage(String chatRoomID, String messageId) async {
    try {
      await _firestore
          .collection('chat_rooms')
          .doc(chatRoomID)
          .collection('messages')
          .doc(messageId)
          .delete();
    } catch (e) {
      print('Error deleting message: $e');
      rethrow;
    }
  }

  // Get new messages stream
  Stream<Map<String, bool>> getNewMessagesStream(String userID) {
    return _firestore.collection("chat_rooms").snapshots().map((snapshot) {
      Map<String, bool> newMessages = {};

      snapshot.docs.forEach((doc) {
        // Check if the current user is the receiver and the message is not seen
        if (doc.id.contains(userID) &&
            doc.data()["messages"] != null &&
            doc.data()["messages"][userID] != null) {
          Map<String, dynamic> messages = doc.data()["messages"];
          messages.forEach((key, value) {
            if (!value["seen"]) {
              newMessages[key] = true;
            }
          });
        }
      });

      return newMessages;
    });
  }
}

class Message {
  final String senderID;
  final String senderEmail;
  final String receiverID;
  final String message;
  final Timestamp timestamp;
  final bool seen;

  Message({
    required this.senderID,
    required this.senderEmail,
    required this.receiverID,
    required this.message,
    required this.timestamp,
    required this.seen,
  });

  Map<String, dynamic> toMap() {
    return {
      'senderID': senderID,
      'senderEmail': senderEmail,
      'receiverID': receiverID,
      'message': message,
      'timestamp': timestamp,
      'seen': seen,
    };
  }
}
