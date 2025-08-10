// ignore_for_file: unused_field

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:ece_community_application/components/my_button.dart';
import 'package:ece_community_application/components/my_textfield.dart';
import 'package:ece_community_application/pages/home_page.dart';
import 'package:ece_community_application/services/auth/auth_service.dart';

class LoginPage extends StatefulWidget {
  final void Function()? onTap;

  const LoginPage({Key? key, required this.onTap}) : super(key: key);

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _pwController = TextEditingController();
  bool _isFocusedEmail = false;
  bool _isFocusedPassword = false;
  double _logoOpacity = 0.0;
  String? passwordError; // Variable to store password error message

  @override
  void initState() {
    super.initState();
    // Trigger the logo animation when the page loads
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() {
        _logoOpacity = 1.0;
      });
    });
  }

  void login(BuildContext context) async {
    final authService = AuthService();

    try {
      // Authenticate the user and get user data
      Map<String, dynamic> userData = await authService.signInWithEmailPassword(
        _emailController.text,
        _pwController.text,
      );

      // Reset error message on successful login
      setState(() {
        passwordError = null;
      });

      // Get the current user's ID from the userData
      String userId = userData['userId'];

      // Get the FCM token
      String? fcmToken = await FirebaseMessaging.instance.getToken();

      // Update the FCM token in Firestore for the logged-in user
      if (fcmToken != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .update({
          'fcmToken': fcmToken,
        });
      }

      // Navigate to HomePage after successful login
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HomePage(userData: userData),
        ),
      );
    } catch (e) {
      // Update error message when login fails
      setState(() {
        passwordError =
            "          Incorrect email or password."; // Display this message on failure
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
                'assets/newlogin.jpg'), // Replace with your image path
            fit: BoxFit.cover,
          ),
        ),
        child: SingleChildScrollView(
          child: Container(
            height: MediaQuery.of(context).size.height,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      AnimatedOpacity(
                        duration: const Duration(seconds: 2),
                        opacity: _logoOpacity,
                        child: Container(
                          height: 200,
                          width: 200,
                          decoration: const BoxDecoration(
                            image: DecorationImage(
                              image: AssetImage(
                                  'assets/eshlo.jpg'), // Replace with your logo
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Welcome to ECE Community",
                        style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Focus(
                        onFocusChange: (hasFocus) {
                          setState(() {
                            _isFocusedEmail = hasFocus;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(seconds: 1),
                          curve: Curves.easeInOut,
                          width: MediaQuery.of(context).size.width * 0.8,
                          child: MyTextfield(
                            hintText: "Email",
                            obscureText: false,
                            controller: _emailController,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Focus(
                        onFocusChange: (hasFocus) {
                          setState(() {
                            _isFocusedPassword = hasFocus;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(seconds: 1),
                          curve: Curves.easeInOut,
                          width: MediaQuery.of(context).size.width * 0.8,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Password field
                              MyTextfield(
                                hintText: "Password",
                                obscureText: true,
                                controller: _pwController,
                              ),
                              const SizedBox(height: 8),
                              // Display error message below the password field
                              if (passwordError != null)
                                Text(
                                  passwordError!,
                                  style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      AnimatedContainer(
                        duration: const Duration(seconds: 1),
                        curve: Curves.easeInOut,
                        width: MediaQuery.of(context).size.width * 0.4,
                        child: MyButton(
                          text: "Login",
                          onTap: () => login(context),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Not a member? ",
                              style: TextStyle(
                                color: Colors.black87,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            GestureDetector(
                              onTap: widget.onTap,
                              child: const Text(
                                "Register Now",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blueAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}