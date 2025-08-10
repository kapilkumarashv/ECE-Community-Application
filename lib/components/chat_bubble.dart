
import 'package:flutter/material.dart';


class ChatBubble extends StatelessWidget {
  final String message;
  final bool isCurrentUser;

  const ChatBubble({
    Key? key,
    required this.message,
    required this.isCurrentUser,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isCurrentUser ? Color.fromARGB(255, 245, 201, 2) : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: isCurrentUser ? Radius.circular(20) : Radius.circular(0),
          topRight: Radius.circular(20),
          bottomLeft: isCurrentUser ? Radius.circular(0) : Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7, // Set a max width
        ),
        child: Text(
          message,
          style: TextStyle(
            color: isCurrentUser ? Color(0xFF004e9b) : Color(0xFF004e9b),
          ),
          overflow: TextOverflow.visible, // Ensure text wraps
          softWrap: true, // Allow soft wrap
        ),
      ),
    );
  }
}
