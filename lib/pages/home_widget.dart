// lib/components/home_widget.dart

import 'package:flutter/material.dart';

class HomeWidget extends StatelessWidget {
  const HomeWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 245, 201, 2),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30.0)),
      ),
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          "SECE Connect",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF004e9b),
            fontSize: 24,
          ),
        ),
      ),
    );
  }
}
