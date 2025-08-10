import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ece_community_application/services/auth/auth_service.dart';
import 'package:ece_community_application/services/chat/chat_service.dart';
import 'package:intl/intl.dart';
import 'package:ece_community_application/components/chat_bubble.dart';
import 'package:ece_community_application/pages/receiver_profile_page.dart';

class ChatPage extends StatefulWidget {
  final String receiverEmail;
  final String receiverID;
  final String receiverUsername; // Added field for username

  ChatPage({
    Key? key,
    required this.receiverEmail,
    required this.receiverID,
    required this.receiverUsername, // Added parameter for username
  }) : super(key: key);

  @override
  _ChatPageState createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ChatService _chatService = ChatService();
  final AuthService _authService = AuthService();
  DateTime? _lastMessageDate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF004e9b),
      appBar: AppBar(
        title: Text(widget.receiverUsername), // Display username in the title
        backgroundColor: Color.fromRGBO(254, 254, 254, 1),
        foregroundColor: Color(0xFF004e9b),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ReceiverProfilePage(receiverID: widget.receiverID),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: _buildMessageList(),
              ),
              _buildUserInput(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMessageList() {
    String senderID = _authService.getCurrentUser()!.uid;
    return StreamBuilder(
      stream: _chatService.getMessages(widget.receiverID, senderID),
      builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text("Error loading messages"));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        _lastMessageDate = null; // Reset at the beginning of each build

        var messages = snapshot.data?.docs.toList() ?? [];

        // Ensure messages are sorted correctly by timestamp
        messages.sort((a, b) => a['timestamp'].compareTo(b['timestamp']));

        return ListView(
          children: messages.map((doc) {
            return _buildMessageItem(doc);
          }).toList(),
        );
      },
    );
  }

  Widget _buildMessageItem(QueryDocumentSnapshot<Object?> doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    bool isCurrentUser = data['senderID'] == _authService.getCurrentUser()!.uid;
    bool isSeen = data['seen'] ?? false;
    Timestamp timeStamp = data['timestamp'];
    DateTime dateTime = timeStamp.toDate();

    // Align messages according to sender
    var alignment =
        isCurrentUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;

    // Mark message as seen if it belongs to the receiver and is not seen yet
    if (!isCurrentUser && !isSeen) {
      _chatService.markMessageAsSeen(doc.id);
    }

    // Determine chat room ID
    String chatRoomID = _getChatRoomID(data['senderID'], data['receiverID']);

    // Display date separators for messages sent on different days
    bool showDateSeparator = _lastMessageDate == null ||
        dateTime.difference(_lastMessageDate!).inDays > 0;
    _lastMessageDate = dateTime;

    return Column(
      crossAxisAlignment: alignment,
      children: [
        if (showDateSeparator)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Row(
              children: [
                const Expanded(
                  child: Divider(
                      thickness: 1, color: Color.fromARGB(255, 245, 201, 2)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Text(
                    "${DateFormat('dd/MM/yyyy').format(dateTime)}",
                    style: const TextStyle(
                        color: Color.fromARGB(255, 245, 201, 2)),
                  ),
                ),
                const Expanded(
                  child: Divider(
                      thickness: 1, color: Color.fromARGB(255, 245, 201, 2)),
                ),
              ],
            ),
          ),
        Row(
          mainAxisAlignment:
              isCurrentUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            ChatBubble(
              message: data['message'],
              isCurrentUser: isCurrentUser,
            ),
            if (isCurrentUser)
              IconButton(
                icon: const Icon(Icons.delete),
                color: Color.fromARGB(255, 253, 252, 252),
                onPressed: () {
                  _showDeleteConfirmationDialog(chatRoomID, doc.id);
                },
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                "${DateFormat('HH:mm').format(dateTime)}",
                style: const TextStyle(
                    fontSize: 10, color: Color.fromARGB(255, 253, 253, 253)),
              ),
              const SizedBox(width: 5),
              if (isCurrentUser)
                Icon(
                  isSeen ? Icons.done_all : Icons.done,
                  size: 12,
                  color:
                      isSeen ? Color.fromARGB(255, 245, 201, 2) : Colors.grey,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUserInput() {
  return Padding(
    padding: const EdgeInsets.only(
        bottom: 20.0, left: 10.0, right: 10.0), 
    child: Row(
      children: [
        Expanded(
          child: MyTextfield(
            controller: _messageController,
            hintText: "Type a message",
            obscureText: false,
          ),
        ),
        SizedBox(width: 10),
        IconButton(
          icon: const Icon(Icons.send, color: Color.fromARGB(255, 250, 250, 250)),
          onPressed: sendMessage,
        ),
      ],
    ),
  );
}

  void sendMessage() async {
    if (_messageController.text.isNotEmpty) {
      await _chatService.sendMessage(
          widget.receiverID, _messageController.text);
      _messageController.clear();
    }
  }

  String _getChatRoomID(String senderID, String receiverID) {
    List<String> ids = [senderID, receiverID];
    ids.sort();
    return ids.join('_');
  }

  void _showDeleteConfirmationDialog(String chatRoomID, String messageID) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor:
              Color.fromARGB(255, 245, 201, 2), // Dialog background color
          title: Text(
            "Do you Want To Delete The Message?",
            style: TextStyle(
                color: Color(0xFF004e9b), fontWeight: FontWeight.bold),
          ),
          actions: [
            // Cancel Button
            Container(
              decoration: BoxDecoration(
                color: Colors.white, // White background for the button
                borderRadius: BorderRadius.circular(30), // Round edges
              ),
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).pop(); // Close the dialog
                },
                child: Text(
                  "Cancel",
                  style: TextStyle(
                    color: Color(0xFF004e9b),
                    fontWeight: FontWeight.bold, // Bold text
                  ),
                ),
              ),
            ),
            // Delete Button
            Container(
              decoration: BoxDecoration(
                color: Colors.white, // White background for the button
                borderRadius: BorderRadius.circular(30), // Round edges
              ),
              child: TextButton(
                onPressed: () {
                  _chatService.deleteMessage(chatRoomID, messageID);
                  Navigator.of(context).pop(); // Close the dialog
                },
                child: Text(
                  "Delete",
                  style: TextStyle(
                    color: Color(0xFF004e9b),
                    fontWeight: FontWeight.bold, // Bold text
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class MyTextfield extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool obscureText;

  const MyTextfield({
    Key? key,
    required this.controller,
    required this.hintText,
    required this.obscureText,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Color.fromARGB(255, 245, 201, 2), // Background color
        borderRadius: BorderRadius.circular(25), // Rounded corners
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        style: TextStyle(
          color: Color(0xFF004e9b), // Text color for the input field
        ),
        maxLines: null, // Allow unlimited lines
        minLines: 1, // Minimum lines
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle:
              TextStyle(color: Colors.white), // Set hint text color to white
          border: InputBorder.none, // Remove default border
          contentPadding: EdgeInsets.symmetric(
              horizontal: 20, vertical: 10), // Padding inside the TextField
        ),
      ),
    );
  }
}
