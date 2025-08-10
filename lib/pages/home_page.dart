
import 'package:ece_community_application/pages/ProfileNew.dart';
import 'package:ece_community_application/pages/kapilai.dart';
import 'package:ece_community_application/pages/posts_list_page.dart';
import 'package:ece_community_application/pages/questions_page.dart';
import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:ece_community_application/pages/chat_page.dart'; // For post uploads
import 'package:ece_community_application/components/user_tile.dart';
import 'package:ece_community_application/services/auth/auth_service.dart';
import 'package:ece_community_application/services/chat/chat_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ece_community_application/pages/post_page.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';

class HomePage extends StatefulWidget {
  final Map<String, dynamic> userData;

  const HomePage({Key? key, required this.userData}) : super(key: key);
  

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  bool _hasUserSelected = false;
  PageController _pageController = PageController();

  Widget currentPage = Center(child: CircularProgressIndicator());
  final ChatService _chatService = ChatService();
  final AuthService _authService = AuthService();
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _searchedUsers = [];
  int _selectedTabIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String userId = FirebaseAuth.instance.currentUser?.uid ?? '';  // Fetch the userId
  String username = FirebaseAuth.instance.currentUser?.displayName ?? '';  // Fetch the username
   bool isOffline = false;
    final usersCollection = FirebaseFirestore.instance.collection('Users');
late AnimationController _controller;
late Animation<Offset> _slideAnimation;
late Animation<double> _fadeAnimation;
final currentUser = FirebaseAuth.instance.currentUser?.uid ?? '';

  // ✅ Declare StreamSubscription properly
  late StreamSubscription connectivitySubscription;
  @override
  void initState() {
    super.initState();
    _loadAppState();
    checkInternetConnection();
    
  _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 800),
  );

  _slideAnimation = Tween<Offset>(
    begin: Offset(1.0, 0), // Start from right
    end: Offset.zero,      // Slide to original position
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
  ));

  _fadeAnimation = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeIn,
  );

  _controller.forward();

  // Optional auto-hide after 3 seconds
  Future.delayed(Duration(seconds: 3), () {
    _controller.reverse();
  });
    
     // Load users and initialize state 
  }
  void checkInternetConnection() {
    connectivitySubscription = Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      final hasInternet = results.any((result) => result != ConnectivityResult.none);

      if (!hasInternet) {
        setState(() {
          isOffline = true;
        });
      } else {
        if (isOffline) {
          showBackOnlineMessage();
        }
        setState(() {
          isOffline = false;
        });
      }
    });
  }

  void showBackOnlineMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("You're back online!"),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }


  void _loadAppState() async {
    final prefs = await SharedPreferences.getInstance();

    // Load state from SharedPreferences
    final searchedUsersJson = prefs.getString('searchedUsers');
    if (searchedUsersJson != null) {
      final List<dynamic> searchedUsersList = jsonDecode(searchedUsersJson);
      setState(() {
        _searchedUsers = List<Map<String, dynamic>>.from(searchedUsersList);
        _hasUserSelected = _searchedUsers.isNotEmpty;
      });
    }

    // Load users from Firestore
    await _loadSearchedUsers();
if (_hasUserSelected) {
    _showChatPage(); // This might cause unintended navigation
} 
    // Listen for updates from Firestore
_chatService.getUsersStream().listen((users) {
   setState(() {
      _users = users
          .where((user) => user["email"] != null && user["uid"] != null)
          .toList();
   });
  

});
  }

// Load hasUserSelected from SharedPreferences
  void _loadHasUserSelected() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _hasUserSelected = prefs.getBool('hasUserSelected') ?? false;
    });
  }

 void _showChatPage() {
    if (_pageController.page?.round() != 0) {
        _pageController.jumpToPage(0);
    }
}

void _showProfilePage() {
    if (_pageController.page?.round() != 1) {
        _pageController.jumpToPage(1);
    }
}

void _showPostsPage() {
    if (_pageController.page?.round() != 2) {
        _pageController.jumpToPage(2);
    }
}









  Future<void> _loadSearchedUsers() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('Users')
            .doc(currentUser.uid)
            .get();

        if (userDoc.exists && userDoc.data()?['selectedUsers'] != null) {
          final List<dynamic> selectedUsers =
              List<dynamic>.from(userDoc.data()?['selectedUsers'] ?? []);

          if (selectedUsers.isNotEmpty) {
            final usersQuery = await FirebaseFirestore.instance
                .collection('Users')
                .where('uid', whereIn: selectedUsers)
                .get();

            final selectedUsersDetails =
                usersQuery.docs.map((doc) => doc.data()).toList();

            setState(() {
              _searchedUsers =
                  List<Map<String, dynamic>>.from(selectedUsersDetails);
              _hasUserSelected = _searchedUsers.isNotEmpty;
            });
          } else {
            setState(() {
              _searchedUsers = [];
              _hasUserSelected = false;
            });
          }
        }
      }
    } catch (error) {
      print("Error loading selectedUsers: $error");
    }
  }

  void _saveSearchedUsers() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('searchedUsers', jsonEncode(_searchedUsers));
  }

void _logout() async {
  bool confirmLogout = await showDialog(
    context: context,
    barrierDismissible: false, // Prevents dismissing by tapping outside
    builder: (BuildContext context) {
      return AlertDialog(
        backgroundColor: Color(0xFF004e9b), // Blue background
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), // Rounded corners
        title: const Text(
          "Confirm Logout",
          style: TextStyle(
            color: Color.fromARGB(255, 245, 201, 2), // Yellow text
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        content: Text(
          "Are you sure you want to logout?",
          style: TextStyle(
            color: Color.fromARGB(255, 245, 201, 2), // Yellow text
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop(false); // Close dialog and return false
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black, // Black background
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20), // Rounded edges
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10), // Button padding
                ),
                child: Text(
                  "No",
                  style: TextStyle(
                    color: Color.fromARGB(255, 245, 201, 2), // Yellow text
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop(true); // Close dialog and return true
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black, // Black background
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20), // Rounded edges
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10), // Button padding
                ),
                child: Text(
                  "Yes",
                  style: TextStyle(
                    color: Color.fromARGB(255, 245, 201, 2), // Yellow text
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );

  if (confirmLogout == true) {
    await _authService.signOut();
    Navigator.of(context).pushReplacementNamed('/login');
  }
}


  void _performSearch() {
    showSearch(
      context: context,
      delegate: UserSearch(_users, (uid) {
        _moveUserToTop(uid); // Move the user to the top in the list
        _showChatPage(); // Refresh the chat page immediately
      }),
    );
  }
@override
Widget build(BuildContext context) {
  final PageController pageController = PageController();
int selectedTabIndex = 0;

  return Scaffold(
    key: _scaffoldKey,
    extendBodyBehindAppBar: true,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 70,
      leading: Padding(
        padding: const EdgeInsets.only(top: 4, left: 8),
        child: Container(
          decoration: BoxDecoration(
            color: Color.fromARGB(255, 0, 0, 0),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () {
              _scaffoldKey.currentState!.openDrawer();
            },
          ),
        ),
      ),
    ),

    drawer: Drawer(
      child: Container(
        color: const Color.fromARGB(255, 245, 201, 2),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Colors.white),
              child: Column(
                children: [
                  Container(
                    alignment: Alignment.center,
                    child: Image.asset(
                      'assets/collegeoglogo.png',
                      height: 80,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Menu',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004e9b),
                      fontSize: 24,
                    ),
                  ),
                ],
              ),
            ),
            _buildMenuItem(Icons.star, 'Credits', () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => CreditsPage()),
              );
            }),
            _buildMenuItem(Icons.upload, 'Uploaded Posts', () {
              _navigateToPostsPage('uploadedPostIds', 'Uploaded Posts');
            }),
            _buildMenuItem(Icons.bookmark, 'Saved Posts', () {
              _navigateToPostsPage('savedPosts', 'Saved Posts', fromSubcollection: true);
            }),
            _buildMenuItem(Icons.person, 'Profile', () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            }),
            _buildMenuItem(Icons.question_answer, 'Questions', () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => QuestionsPage()),
              );
            }),
            _buildMenuItem(Icons.logout, 'Log Out', _logout),
          ],
        ),
      ),
    ),

    body: Stack(
      children: [
        PageView(
          controller: pageController,
          onPageChanged: (index) {
            setState(() {
              selectedTabIndex = index;
            });
          },
          children: [
            PostsPage(),
            QuestionsPage(), // ✅ Add QuestionsPage here
          ],
        ),

        StreamBuilder<DocumentSnapshot>(
          stream: usersCollection.doc(currentUser).snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data?.data() == null) return SizedBox();
            final String username = snapshot.data!.get('username') ?? 'No Username';

            return Positioned(
              top: 40,
              right: 20,
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.9),
                          spreadRadius: 3,
                          blurRadius: 10,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Text(
                      'Hi $username',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color.fromARGB(255, 245, 201, 2),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    ),

    bottomNavigationBar: BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.black,
      currentIndex: selectedTabIndex,
      onTap: (index) {
        if (selectedTabIndex != index) {
          setState(() {
            selectedTabIndex = index;
          });
          pageController.jumpToPage(index);
        }
      },
      selectedItemColor: Color.fromARGB(255, 245, 201, 2),
      unselectedItemColor: Colors.white,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.post_add), label: 'Posts'),
        BottomNavigationBarItem(icon: Icon(Icons.question_answer), label: 'Questions'), // ✅ New
      ],
    ),

    floatingActionButton: Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.6),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ChatScreen()),
          );
        },
        backgroundColor: Colors.black87,
        elevation: 0.8,
        child: const Text(
          "AI",
          style: TextStyle(
            color: Color.fromARGB(255, 245, 201, 2),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
    ),
    floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
  );
}

  @override
void dispose() {
  _pageController.dispose();
  super.dispose();
  connectivitySubscription.cancel(); // ✅ Prevents memory leaks
    super.dispose();
}
Widget _buildMenuItem(IconData icon, String label, VoidCallback onTap) {
  return Container(
    margin: const EdgeInsets.symmetric(vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
    ),
    child: ListTile(
      leading: Icon(icon, color: const Color(0xFF004e9b)),
      title: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Color(0xFF004e9b),
          fontSize: 18,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, color: Color(0xFF004e9b)),
      onTap: onTap,
    ),
  );
}

void _navigateToPostsPage(String fieldOrCollection, String title, {bool fromSubcollection = false}) async {
  try {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser != null) {
      final userRef = FirebaseFirestore.instance.collection('Users').doc(currentUser.uid);
      List<String> postIds = [];

      if (fromSubcollection) {
        // Fetch from subcollection (e.g., "savedPosts")
        final subcollectionSnapshot = await userRef.collection(fieldOrCollection).get();
        postIds = subcollectionSnapshot.docs.map((doc) => doc.id).toList();
        print("Retrieved post IDs from subcollection: $postIds");
      } else {
        // Fetch from field (e.g., "uploadedPostIds")
        final userDoc = await userRef.get();
        if (userDoc.exists) {
          postIds = List<String>.from(userDoc.data()?[fieldOrCollection] ?? []);
          print("Retrieved post IDs from user document field: $postIds");
        }
      }

      if (postIds.isNotEmpty) {
        final postsQuery = await FirebaseFirestore.instance
            .collection('posts')
            .where(FieldPath.documentId, whereIn: postIds)
            .get();

        if (postsQuery.docs.isEmpty) {
          print("No posts found with the given post IDs.");
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('No posts found for $title.')),
            );
          }
        } else {
          print("Posts found: ${postsQuery.docs.length}");

          final posts = postsQuery.docs
              .map((doc) {
                final data = doc.data();
                data['id'] = doc.id;
                return data;
              })
              .toList()
            ..sort((a, b) => b['id'].compareTo(a['id'])); // Optional sorting

          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PostsListPage(
                  title: title,
                  posts: posts,
                  currentUserId: currentUser.uid,
                ),
              ),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No post found in $title.')),
          );
        }
      }
    } else {
      print('No user is currently logged in.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please log in to view posts.')),
        );
      }
    }
  } catch (error) {
    print('Error loading posts: $error');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load posts. Please try again.')),
      );
    }
  }
}


Widget _buildChatPage() {
  return Stack(
    children: [
      // Background Image
      Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage("assets/homenew.jpg"),
            fit: BoxFit.cover,
          ),
        ),
      ),

      // Main UI
      Column(
        children: [
          // Top Header with space for back arrow
          Stack(
            children: [
              Container(
                height: 80,
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 245, 201, 2),
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30.0)),
                  border: Border.all(color: const Color.fromARGB(255, 245, 201, 2), width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.9),
                      spreadRadius: 4,
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                alignment: Alignment.bottomCenter,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Text(
                    "SECE Connect",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004e9b),
                      fontSize: 24,
                    ),
                  ),
                ),
              ),

              // 🔙 Back Arrow Button
              Positioned(
                left: 10,
                top: 30,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black, size: 28),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Info Box
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      spreadRadius: 3,
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 800),
                      tween: Tween(begin: 0.0, end: 1.0),
                      curve: Curves.elasticOut,
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: child,
                        );
                      },
                      child: Container(
                        height: 100,
                        width: 100,
                        decoration: const BoxDecoration(
                          image: DecorationImage(
                            image: AssetImage("assets/collegeoglogo.png"),
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "SECE Connect",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 20),
                        child: const Text(
                          "This app is exclusively created for SECE ECE students to foster collaboration and communication between current students and alumni.\n\nWhether you're a student seeking career guidance, technical help, or just advice from those who've been in your shoes, or you're an alum wanting to give back to the community – SECE Connect bridges that gap.\n\nIt also offers dedicated group chats for sharing events, updates, resources, and any kind of relevant information that helps build a strong, connected ECE community.\n\nYou can use this space to ask doubts, connect with seniors, collaborate on projects, or even plan alumni meetups. This app is all about sharing, growing, and helping each other. Let’s strengthen the bond between SECE students and alumni to build a bright future together!",
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.black,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.justify,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),

      // Offline Banner (Optional)
      if (isOffline)
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(12),
            color: Colors.red,
            child: const Center(
              child: Text(
                "No Internet Connection",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
    ],
  );
}


  void _moveUserToTop(String uid) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null) {
        final user = _users.firstWhere(
          (user) => user["uid"] == uid,
          orElse: () => <String, dynamic>{},
        );

        if (user.isNotEmpty) {
          setState(() {
            _searchedUsers
                .removeWhere((searchedUser) => searchedUser["uid"] == uid);
            _searchedUsers.insert(0, user);
            _hasUserSelected = true;
          });

          final userDocRef = FirebaseFirestore.instance
              .collection('Users')
              .doc(currentUser.uid);
          await userDocRef.update({
            'selectedUsers': FieldValue.arrayUnion([uid]),
          });

          final prefs = await SharedPreferences.getInstance();
          prefs.setString('searchedUsers', jsonEncode(_searchedUsers));
          prefs.setBool('hasUserSelected', true);
        }
      }
    } catch (error) {
      print("Error updating selectedUsers: $error");
    }
  }

  Widget _buildWelcomeBox() {
    return Center(
      child: Container(
        padding: EdgeInsets.all(20),
        margin: EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
                color: Colors.black26, blurRadius: 10, offset: Offset(0, 5)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/collegeoglogo.png', height: 100),
            SizedBox(height: 10),
            Text(
              "Welcome To SECE Connect",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF004e9b),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  } 

Widget _buildUserList() {
  final currentUser = FirebaseAuth.instance.currentUser;
    return ListView.builder(
      itemCount: _searchedUsers.length,
      itemBuilder: (context, index) {
        final user = _searchedUsers[index];
        String username =
            user["username"] ?? user["email"]?.split('@')[0] ?? 'Unknown';
        String bio = user["bio"] ?? 'No bio available';
        String profilePhotoUrl = user["ProfilePhotoUrl"] ?? ""; 
        return Container(
          margin: EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.8),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 5,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: UserTile(
            // Use the UserTile instead of ListTile
          username: username,
          bio: bio,
          userId: user['uid'],
         currentUserId: currentUser?.uid ?? "",
          profilePhotoUrl: profilePhotoUrl, // Pass the user's unique ID
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatPage(
                    receiverEmail: user['email'], // Pass the receiver's email
                    receiverID: user['uid'], // Pass the receiver's user ID
                    receiverUsername: username, // Pass the receiver's username
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}


class UserSearch extends SearchDelegate<String> {
  final List<Map<String, dynamic>> users;
  final Function(String) onUserTap;

  UserSearch(this.users, this.onUserTap);

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
        icon: Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.arrow_back),
      onPressed: () {
        close(context, '');
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    final results = users
        .where((user) =>
            (user["bio"] != null &&
                user["bio"].toLowerCase().contains(query.toLowerCase())) ||
            (user["username"] != null &&
                user["username"].toLowerCase().contains(query.toLowerCase())))
        .toList();

    if (results.isEmpty) {
      return const Center(child: Text('No users found.'));
    }

    return ListView(
      children: results.map((user) {
        String username =
            user["username"] ?? user["email"]?.split('@')[0] ?? 'Unknown';
        String bio = user["bio"] ?? 'No bio available';

        return ListTile(
          title: Text(username),
          subtitle: Text(bio),
          onTap: () {
            // Trigger the onUserTap function when a user is selected
            onUserTap(user["uid"]); // Pass the user's UID
            // Navigate to the chat page for the selected user
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatPage(
                  receiverEmail: user['email'],
                  receiverID: user['uid'],
                  receiverUsername: username,
                ),
              ),
            );
          },
        );
      }).toList(),
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = query.isEmpty
        ? users
        : users.where((user) {
            String username = user["username"] ?? "";
            String bio = user["bio"] ?? "";
            return username.toLowerCase().contains(query.toLowerCase()) ||
                bio.toLowerCase().contains(query.toLowerCase());
          }).toList();

    return ListView(
      children: suggestions.map((user) {
        String username =
            user["username"] ?? user["email"]?.split('@')[0] ?? 'Unknown';
        String bio = user["bio"] ?? 'No bio available';

        return ListTile(
          title: Text(username),
          subtitle: Text(bio),
          onTap: () {
            onUserTap(user["uid"]);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatPage(
                  receiverEmail: user['email'],
                  receiverID: user['uid'],
                  receiverUsername: username,
                ),
              ),
            );
          },
        );
      }).toList(),
    );
  }
}

class CreditsPage extends StatelessWidget {
  const CreditsPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Credits')),
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
                "assets/credits.jpg"), // Replace with your image path
            fit: BoxFit.cover, // This will make the image cover the entire area
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Our Mentor title
              Text(
                'OUR MENTOR:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: Colors
                      .white, // Set the text color to white for better visibility
                ),
              ),
              SizedBox(height: 10), // Spacing

              // Mentor name in a box with shadow effect
              GestureDetector(
                onTap: () {
                  const url =
                      'https://www.linkedin.com/in/kiruthika-venugopalan-7930b8188/?originalSubdomain=in';
                  _launchURL(url); // Correctly launch the URL
                },
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Color.fromARGB(
                        255, 250, 250, 250), // Dark blue background
                    borderRadius: BorderRadius.circular(10), // Rounded corners
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26, // Shadow color
                        blurRadius: 10, // Shadow blur effect
                        offset: Offset(0, 5), // Shadow offset
                      ),
                    ],
                  ),
                  child: Text(
                    'Dr. V. Kiruthika AP/ECE',
                    style: TextStyle(
                      color: Color(0xFF004e9b), // Text color
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 30), // Spacing

              // Team Members title
              Text(
                'DEVELOPED BY:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: Colors
                      .white, // Set the text color to white for better visibility
                ),
              ),
              SizedBox(height: 10), // Spacing

              // Kapil in a box with shadow effect
              GestureDetector(
                onTap: () {
                  const url =
                      'https://www.linkedin.com/in/kapil-kumarash-v-7155772ab?utm_source=share&utm_campaign=share_via&utm_content=profile&utm_medium=android_app';
                  _launchURL(url); // Correctly launch the URL
                },
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Color.fromARGB(
                        255, 250, 251, 252), // Dark blue background
                    borderRadius: BorderRadius.circular(10), // Rounded corners
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26, // Shadow color
                        blurRadius: 10, // Shadow blur effect
                        offset: Offset(0, 5), // Shadow offset
                      ),
                    ],
                  ),
                  child: Text(
                    'Kapil Kumarash V - 23EC060(LEAD)',
                    style: TextStyle(
                      color: Color(0xFF004e9b), // Text color
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 10), // Spacing

              // Anbuselvan in a box with shadow effect
              GestureDetector(
                onTap: () {
                  const url =
                      'https://www.linkedin.com/in/anbuselvann?utm_source=share&utm_campaign=share_via&utm_content=profile&utm_medium=android_app';
                  _launchURL(url); // Correctly launch the URL
                },
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Color.fromARGB(
                        255, 252, 252, 252), // Dark blue background
                    borderRadius: BorderRadius.circular(10), // Rounded corners
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26, // Shadow color
                        blurRadius: 10, // Shadow blur effect
                        offset: Offset(0, 5), // Shadow offset
                      ),
                    ],
                  ),
                  child: Text(
                    'Anbuselvan N - 23EC006',
                    style: TextStyle(
                      color: Color(0xFF004e9b), // Text color
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 30), // Spacing

              // Paper Published By title
              Text(
                'PAPER PUBLISHED BY:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: Colors
                      .white, // Set the text color to white for better visibility
                ),
              ),
              SizedBox(height: 10), // Spacing

              // Vomkar in a box with shadow effect
              GestureDetector(
                onTap: () {
                  const url =
                      'https://www.linkedin.com/in/vomkar-b-s-aa5728283/';
                  _launchURL(url); // Correctly launch the URL
                },
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Color.fromARGB(
                        255, 254, 254, 254), // Dark blue background
                    borderRadius: BorderRadius.circular(10), // Rounded corners
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26, // Shadow color
                        blurRadius: 10, // Shadow blur effect
                        offset: Offset(0, 5), // Shadow offset
                      ),
                    ],
                  ),
                  child: Text(
                    'Vomkar B S - 23EC186',
                    style: TextStyle(
                      color: Color(0xFF004e9b), // Text color
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // URL launcher function
  void _launchURL(String url) async {
    Uri uri = Uri.parse(url); // Use Uri.parse for URL
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw 'Could not launch $url';
    }
  }
}

// To get the current user ID

// Use flutter_pdfview for local file rendering

