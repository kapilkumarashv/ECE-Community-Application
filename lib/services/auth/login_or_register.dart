
import 'package:ece_community_application/pages/home_page.dart';
import 'package:ece_community_application/pages/login_page.dart';
import 'package:ece_community_application/pages/register_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginOrRegister extends StatefulWidget {
  const LoginOrRegister({super.key});

  @override
  State<LoginOrRegister> createState() => _LoginOrRegisterState();
}

class _LoginOrRegisterState extends State<LoginOrRegister> {
  bool showLoginPage = true;

  void togglePages() {
    setState(() {
      showLoginPage = !showLoginPage;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Check if the user is authenticated
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasData) {
            // If the user is logged in, show the HomePage
            return HomePage(
              userData: {
                'username': snapshot.data!.email,
                // Add other user data if needed
              },
            );
          } else {
            // If the user is not logged in, show the Login or Register page
            return showLoginPage
                ? LoginPage(onTap: togglePages)
                : RegisterPage(onTap: togglePages);
          }
        },
      ),
    );
  }
}
