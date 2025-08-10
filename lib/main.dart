


import 'package:ece_community_application/firebase_options.dart';
import 'package:ece_community_application/pages/splash_page.dart';
import 'package:ece_community_application/themes/theme_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

// Entry point of the application
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize Firebase Messaging
  FirebaseMessaging messaging = FirebaseMessaging.instance;

  // Request permission to display notifications
  NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  print('User granted permission: ${settings.authorizationStatus}');

  // Optionally handle background messages
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Initialize the app with the ThemeProvider
  runApp(
    
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: const MyApp(),
    ),
  );
}


// Background message handler function
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(); // Ensure Firebase is initialized
  print('Handling a background message: ${message.notification?.title}');
  // Handle the background message here
  // You might want to use Firebase messaging APIs to update data or perform specific actions
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Initialize a GlobalKey for navigation
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Received a message while in foreground: ${message.notification?.title}');
      // Optionally, show a dialog or update the UI
    });

    // Handle notification clicks when the app is in the background or terminated
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('Notification clicked! Message: ${message.notification?.title}');
      _handleNotificationClick(message);
    });

    // Optionally, handle initial message when the app is launched by a notification
    _checkForInitialMessage();
  }

  // Function to handle navigation based on the notification data
  void _handleNotificationClick(RemoteMessage message) {
    if (message.data['click_action'] == 'FLUTTER_NOTIFICATION_CLICK') {
      String? chatRoomId = message.data['chatRoomId'];
      if (chatRoomId != null) {
        // Use the navigator key to navigate to the chat page
        _navigatorKey.currentState?.pushNamed(
          '/chat',
          arguments: chatRoomId,
        );
      }
    }
  }

  // Function to check if the app was launched by a notification
  Future<void> _checkForInitialMessage() async {
    RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationClick(initialMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey, // Set the navigator key
      debugShowCheckedModeBanner: false,
      home: SplashPage(), // Set SplashPage as the initial home page
      routes: {
        '/chat': (context) {
          // Retrieve the chatRoomId from the arguments
          final String chatRoomId = ModalRoute.of(context)!.settings.arguments as String;
          return ChatPage(chatRoomId: chatRoomId);
        },
        // Add other routes here
      },
      theme: Provider.of<ThemeProvider>(context).themeData,
    );
  }
}

// Example ChatPage widget
class ChatPage extends StatelessWidget {
  final String chatRoomId;

  const ChatPage({required this.chatRoomId, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Chat Room $chatRoomId'),
      ),
      body: Center(
        child: Text('Welcome to chat room $chatRoomId'),
      ),
    );
  }
}
