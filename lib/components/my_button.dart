import 'package:flutter/material.dart';

class MyButton extends StatelessWidget {
  final void Function()? onTap;
  final String text;
  final Color color;
  final double borderRadius;
  final Color textColor;

  const MyButton({
    super.key,
    required this.text,
    required this.onTap,
    this.color = const Color(0xFFffe600), // Button color changed to 0xFFffe600
    this.borderRadius = 30.0, // Default border radius
    this.textColor = const Color(0xFF004e9b), // Text color changed to 0xFF004e9b
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 25),
        margin: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold, // Makes the text bold
            ),
          ),
        ),
      ),
    );
  }
}
