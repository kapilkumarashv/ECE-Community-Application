import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  // Function to send a notification to a receiver
  static Future<void> sendNotificationToReceiver(
      String receiverId, String senderName, String messageText) async {
    // Fetch the receiver's FCM token from Firestore
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(receiverId)
        .get();
    
    if (userDoc.exists) {
      String? receiverToken = userDoc['fcmtoken'];

      if (receiverToken != null) {
        // Define your FCM server key from Firebase Console
        const String serverKey = 'YOUR_FCM_SERVER_KEY';

        // Define notification payload
        final notificationPayload = {
          'to': receiverToken,
          'notification': {
            'title': 'New Message from $senderName',
            'body': messageText,
            'sound': 'default',
          },
          'data': {
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            'status': 'done',
          },
        };

        // Send the notification via HTTP POST
        final response = await http.post(
          Uri.parse('https://fcm.googleapis.com/fcm/send'),
          headers: <String, String>{
            'Content-Type': 'application/json',
            'Authorization': 'key=$serverKey',
          },
          body: jsonEncode(notificationPayload),
        );

        if (response.statusCode == 200) {
          print('Notification sent successfully');
        } else {
          print('Error sending notification: ${response.body}');
        }
      }
    }
  }
} 