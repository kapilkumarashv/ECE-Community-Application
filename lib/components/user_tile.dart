import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';

class UserTile extends StatelessWidget {
  final String username;
  final String bio;
  final String userId;
  final String currentUserId;
  final String profilePhotoUrl;
  final VoidCallback onTap;

  const UserTile({
    Key? key,
    required this.username,
    required this.bio,
    required this.userId,
    required this.currentUserId,
    required this.profilePhotoUrl,
    required this.onTap,
  }) : super(key: key);

  String getChatRoomId(String user1, String user2) {
    List<String> ids = [user1, user2]..sort();
    return ids.join("_");
  }

  @override
  Widget build(BuildContext context) {
    String chatRoomId = getChatRoomId(currentUserId, userId);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 5, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            // Profile Photo with Border & Clickable Feature
GestureDetector(
  onTap: () {
    if (profilePhotoUrl.isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          child: FutureBuilder(
            future: precacheImage(NetworkImage(profilePhotoUrl), context),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return SizedBox(
                  width: 300,
                  height: 300,
                  child: Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF004e9b)), // Blue spinner
                      strokeWidth: 3,
                    ),
                  ),
                );
              } else if (snapshot.hasError) {
                return SizedBox(
                  width: 300,
                  height: 300,
                  child: Center(
                    child: Icon(Icons.error, color: Colors.red, size: 50),
                  ),
                );
              } else {
                return Stack(
                  alignment: Alignment.topRight,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        profilePhotoUrl,
                        fit: BoxFit.cover,
                        width: 300,
                        height: 300,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                );
              }
            },
          ),
        ),
      );
    }
  },
  child: Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: const Color(0xFF004e9b),
        width: 3,
      ),
    ),
    child: CircleAvatar(
      radius: 24,
      backgroundColor: const Color.fromARGB(255, 245, 201, 2),
      backgroundImage: profilePhotoUrl.isNotEmpty
          ? CachedNetworkImageProvider(profilePhotoUrl)
          : null,
      child: profilePhotoUrl.isEmpty
          ? Text(
              username.isNotEmpty ? username[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Color(0xFF004e9b),
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            )
          : null,
    ),
  ),
),

            const SizedBox(width: 16),
            
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    username,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('chat_rooms')
                        .doc(chatRoomId)
                        .collection('messages')
                        .orderBy('timestamp', descending: true)
                        .limit(1)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Text("Loading...", style: TextStyle(color: Colors.grey));
                      }

                      if (snapshot.hasError) {
                        return const Text("Error loading message", style: TextStyle(color: Colors.red));
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Text(
                          bio,
                          style: const TextStyle(color: Colors.grey),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        );
                      }

                      try {
                        var latestMessage = snapshot.data!.docs.first;
                        Map<String, dynamic> messageData = latestMessage.data() as Map<String, dynamic>;
                        String messageText = messageData['message'] ?? 'No text';
                        String senderId = messageData['senderID'] ?? 'Unknown';
                        bool isSentByCurrentUser = senderId == currentUserId;

                        return RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: isSentByCurrentUser ? "You: " : "",
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                              ),
                              TextSpan(
                                text: messageText,
                                style: const TextStyle(color: Colors.black87),
                              ),
                            ],
                          ),
                        );
                      } catch (e) {
                        return Text(
                          bio,
                          style: const TextStyle(color: Colors.grey),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
