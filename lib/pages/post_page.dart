// ignore_for_file: duplicate_import

import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:ece_community_application/pages/post_card.dart';
import 'package:ece_community_application/pages/receiver_profile_page.dart';
import 'package:ece_community_application/pages/upload_post_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_view/photo_view.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
class PostsPage extends StatelessWidget {
  
  @override
  Widget build(BuildContext context) {
    final String currentUserId =
        FirebaseAuth.instance.currentUser!.uid; // Get the current user ID
    
return Scaffold(
  body: Stack(
    children: [
      // Background Image
      Positioned.fill(
        child: Image.asset(
          'assets/postpagefinal100.jpg', // Replace with your actual image path
          fit: BoxFit.cover, // Ensures the image covers the whole screen
        ),
      ),

      // Main Content
      Column(
        children: [
          // Custom header
Container(
  height: 100, // Outer container (creates space for shadow)
  decoration: BoxDecoration(
    color: Colors.transparent, // ✅ Ensures only the inner container has color
  ),
  child: Column(
    children: [
      Container(
        height: 80, // ✅ Inner container (actual header)
        decoration: BoxDecoration(
          color: const Color.fromARGB(255, 245, 201, 2),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(30.0)),
          border: Border.all(color: Color.fromARGB(255, 245, 201, 2), width: 4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.7), // ✅ Stronger shadow effect
              spreadRadius: 4, // ✅ Prevents shadow from blending with content
              blurRadius: 20,
              offset: Offset(0, 10), // ✅ Moves shadow downward
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Padding(
          padding: const EdgeInsets.only(top: 21.0),
          child: Text(
            "ECE Community App",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF004e9b),
              fontSize: 24,
            ),
          ),
        ),
      ),
    ],
  ),
),




          // Expanded widget for displaying posts
         Expanded(
  child: StreamBuilder<QuerySnapshot>(
    stream: FirebaseFirestore.instance
        .collection('posts')
        .orderBy('timestamp', descending: true)
        .snapshots(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return Center(child: CircularProgressIndicator());
      }

      var posts = snapshot.data!.docs;

      return ListView.builder(
        itemCount: posts.length,
        itemBuilder: (context, index) {
          var postId = posts[index].id; // 👈 Only the ID
          return PostTile(
            postId: postId,
            currentUserId: currentUserId,
          );
        },
      );
    },
  ),
),

        ],
      ),
    ],
  ),

  // Floating Action Button
floatingActionButton: Container(
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(15), // ✅ Keeps previous shape
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.7), // ✅ Stronger shadow color
        spreadRadius: 4, // ✅ Slightly wider shadow
        blurRadius: 15, // ✅ Soft blur for depth
        offset: Offset(0, 6), // ✅ Moves shadow downward
      ),
    ],
  ),
  child: FloatingActionButton(
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => UploadPostPage()),
      );
    },
    backgroundColor: Color.fromARGB(255, 255, 255, 255),
    elevation: 0, // ✅ Removes default elevation (using custom shadow)
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(15), // ✅ Keeps the previous shape
    ),
    child: const Icon(
      Icons.add,
      color: Color.fromARGB(255, 0, 0, 0),
    ),
  ),
),

);

  }
}

class PostTile extends StatefulWidget {
  final String postId;
  final String currentUserId;
  
  const PostTile({required this.postId, required this.currentUserId});

  @override
  State<PostTile> createState() => _PostTileState();
}

class _PostTileState extends State<PostTile> with AutomaticKeepAliveClientMixin  {
  bool isSaved = false;
  bool isLiked = false;
  bool hasViewed = false;
  bool isOffline = false;
  final Set<String> _viewedPostCache = {};
  Map<String, Future<DocumentSnapshot>> _userFutures = {};

  late StreamSubscription connectivitySubscription;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fetchSavedState();
    
    _checkUserView();
    _checkInternetConnection();
    _checkIfLiked();
  }
  void _checkIfLiked() async {
  final likeDoc = await FirebaseFirestore.instance
      .collection('posts')
      .doc(widget.postId)
      .collection('likes')
      .doc(widget.currentUserId)
      .get();

  // Optional: Safety net – prevent self-likes from appearing as active
  final postSnapshot = await FirebaseFirestore.instance
      .collection('posts')
      .doc(widget.postId)
      .get();

  final createdBy = postSnapshot.data()?['createdBy'];

  if (mounted) {
    setState(() {
      // Even if a like exists, ignore it if the user created the post
      isLiked = likeDoc.exists && widget.currentUserId != createdBy;
    });
  }
}

  void _checkInternetConnection() {
    connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      final hasInternet = results.any((r) => r != ConnectivityResult.none);
      if (mounted) {
        setState(() {
          isOffline = !hasInternet;
        });

        if (hasInternet && isOffline) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("You're back online!"),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    connectivitySubscription.cancel();
    super.dispose();
  }

  void _fetchSavedState() async {
    final userDoc = await FirebaseFirestore.instance
        .collection('Users')
        .doc(widget.currentUserId)
        .get();

    final List saved = userDoc.data()?['savedPostIds'] ?? [];
    if (mounted) {
      setState(() {
        isSaved = saved.contains(widget.postId);
      });
    }
  }

  void _toggleSavePost() async {
    final userRef = FirebaseFirestore.instance.collection('Users').doc(widget.currentUserId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      final data = snapshot.data() as Map<String, dynamic>;
      List<String> saved = List<String>.from(data['savedPostIds'] ?? []);

      if (saved.contains(widget.postId)) {
        saved.remove(widget.postId);
      } else {
        saved.insert(0, widget.postId);
      }

      transaction.update(userRef, {'savedPostIds': saved});

      if (mounted) {
        setState(() => isSaved = saved.contains(widget.postId));
      }
    });
  }

  void _toggleLike() async {
    final likeRef = FirebaseFirestore.instance
        .collection('posts')
        .doc(widget.postId)
        .collection('likes')
        .doc(widget.currentUserId);

    final doc = await likeRef.get();
    if (doc.exists) {
      await likeRef.delete();
      if (mounted) setState(() => isLiked = false);
    } else {
      await likeRef.set({'likedAt': FieldValue.serverTimestamp()});
      if (mounted) setState(() => isLiked = true);
    }
  }

  

 void _checkUserView() async {
    if (_viewedPostCache.contains(widget.postId)) return;

    _viewedPostCache.add(widget.postId);

    final viewRef = FirebaseFirestore.instance
        .collection('posts')
        .doc(widget.postId)
        .collection('views')
        .doc(widget.currentUserId);

    final viewDoc = await viewRef.get();
    if (!viewDoc.exists) {
      await viewRef.set({'viewedAt': FieldValue.serverTimestamp()});
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('posts').doc(widget.postId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return SizedBox(); // Or loader

        final post = snapshot.data!;
        final data = post.data() as Map<String, dynamic>;

    
    // Fetching post details
    DateTime postDate = data['timestamp']?.toDate() ?? DateTime.now();
    String fileType = data['fileType'] ?? 'unknown';
    String fileUrl = data['fileUrl'] ?? '';
    List<dynamic> photosUrls = data['photosUrls'] ?? [];
    String videoUrl = data['videoUrl'] ?? '';
    String description = data['description'] ?? 'No description available';
    String username = data['username'] ?? 'Unknown User';
    final userId = post['userId'];

// Cache the future only once per userId
_userFutures[userId] ??= FirebaseFirestore.instance.collection('Users').doc(userId).get();

    // Convert time to 12-hour format
    String formatTime(DateTime dateTime) {
      return DateFormat('hh:mm a').format(dateTime);
    }

    // Safely accessing post data with null check
    
    
    

    // Function to increment view count for unique users
  

    return Card(
      margin: const EdgeInsets.all(8.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Yellow background covering the entire card
          Positioned.fill(
            child: Container(
              color: Color.fromARGB(255, 245, 201, 2), // Yellow background
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
Container(
  width: double.infinity,
  color: Colors.white,
  padding: EdgeInsets.all(12.0),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      // Fetch user profile photo from Firestore
      FutureBuilder<DocumentSnapshot>(
        future: _userFutures[userId],
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
      return CircleAvatar(
        radius: 16, // Small size
        backgroundColor: Colors.grey[300],
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    if (snapshot.hasError) {
      return CircleAvatar(
        radius: 16,
        backgroundColor: Colors.grey[300],
        child: Icon(Icons.error, size: 16, color: Colors.red), // Show error icon
      );
    }

    if (!snapshot.hasData || !snapshot.data!.exists) {
      return CircleAvatar(
        radius: 16,
        backgroundColor: Colors.grey[300],
        child: Icon(Icons.person, size: 16, color: Colors.white),
      );
    }

    // ✅ Fetch fields safely
Map<String, dynamic> userData = snapshot.data!.data() as Map<String, dynamic>;

    String profilePhotoUrl = userData['ProfilePhotoUrl'] ?? '';
    String username = userData['username'] ?? "Unknown User";

          return Row(
            children: [
GestureDetector(
  onTap: () {
    if (profilePhotoUrl.isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.all(16),
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                height: 300,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  image: DecorationImage(
                    image: CachedNetworkImageProvider(profilePhotoUrl),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: IconButton(
                  icon: Icon(Icons.close, color: Colors.black),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      );
    }
  },
  child: Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Color(0xFF004e9b), width: 3),
    ),
    child: CircleAvatar(
      radius: 16,
      backgroundColor: Colors.grey[300],
      child: profilePhotoUrl.isNotEmpty
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: profilePhotoUrl,
                width: 32, // double the radius for full coverage
                height: 32,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    CircularProgressIndicator(strokeWidth: 2),
                errorWidget: (context, url, error) =>
                    Icon(Icons.person, size: 16, color: Colors.white),
              ),
            )
          : Icon(Icons.person, size: 16, color: Colors.white),
    ),
  ),
),

              SizedBox(width: 8), // Space between image and text

              // Column for timestamp & username
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Post Date (timestamp moved up)
                  Text(
                    "Posted on ${postDate.day}/${postDate.month}/${postDate.year} at ${formatTime(postDate)}",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 2), // Small spacing

                  // Username under timestamp
                  Text(
                    username,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004e9b), // Blue color
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),

      const Spacer(), // Pushes the delete and save buttons to the right

      // Delete Button (Now placed before the save button)
      if (widget.currentUserId == (post.data() as Map<String, dynamic>)['userId'])

        IconButton(
          icon: Icon(Icons.delete, color: Colors.red),
          onPressed: () {
           String postId = post.id; 
_showDeleteConfirmationDialog(context, postId);

          },
        ),

      // Save Icon Positioned at Top-Right
       SavedStatusWidget(
  currentUserId: widget.currentUserId,
  postId: widget.postId,
),

    ],
  ),
),



              // Full Container for yellow background wrapping everything
              Container(
                padding: EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (description.isNotEmpty)
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    SizedBox(height: 8),
                    if (fileType == 'pdf' && fileUrl.isNotEmpty)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF004e9b),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PDFViewScreen(url: fileUrl),
                            ),
                          );
                        },
                        child: Text(
                          "Open PDF",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
if (fileType == 'photos' && photosUrls.isNotEmpty)
  GestureDetector(
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              PhotosViewerPage(photos: photosUrls.cast<String>()),
        ),
      );
    },
    child: photosUrls.length == 1
        ? Container(
            width: double.infinity,
            constraints: BoxConstraints(maxHeight: 400), // Limit max height
            child: Image.network(
              photosUrls.first,
              fit: BoxFit.contain, // Ensures the image doesn't exceed bounds
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) {
                  return child; // Image loaded, show normally
                }
                return Center(
                  child: CircularProgressIndicator(), // Show loading spinner
                );
              },
            ),
          )
        : Container(
            width: double.infinity,
            child: GridView.count(
              physics: NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              crossAxisCount: 2,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
              childAspectRatio: 1,
              children: List.generate(
                photosUrls.length > 4 ? 4 : photosUrls.length,
                (index) {
                  if (index == 3 && photosUrls.length > 4) {
                    return Stack(
                      children: [
                        Image.network(
                          photosUrls[index],
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) {
                              return child;
                            }
                            return Center(
                              child: CircularProgressIndicator(),
                            );
                          },
                        ),
                        Container(
                          color: Colors.black.withOpacity(0.5),
                          child: Center(
                            child: Text(
                              '+${photosUrls.length - 4}',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  } else {
                    return Image.network(
                      photosUrls[index],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) {
                          return child;
                        }
                        return Center(
                          child: CircularProgressIndicator(),
                        );
                      },
                    );
                  }
                },
              ),
            ),
          ),
  ),


                    if (fileType == 'video' && videoUrl.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  VideoPlayerPage(videoUrl: videoUrl),
                            ),
                          );
                        },
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            AspectRatio(
                              aspectRatio: 16 / 9,
                              child: videoUrl.contains('youtube.com') ||
                                      videoUrl.contains('youtu.be')
                                  ? Image.network(
                                      getYouTubeThumbnailUrl(videoUrl),
                                      fit: BoxFit.cover,
                                      loadingBuilder:
                                          (context, child, loadingProgress) {
                                        if (loadingProgress == null) {
                                          return child;
                                        } else {
                                          return Container(
                                            color: Colors.black,
                                          );
                                        }
                                      },
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        return Center(child: Icon(Icons.error));
                                      },
                                    )
                                  : FutureBuilder<String?>(
                                      future: generateThumbnail(videoUrl),
                                      builder: (context, snapshot) {
                                        if (snapshot.connectionState ==
                                            ConnectionState.done) {
                                          if (snapshot.hasData &&
                                              snapshot.data!.isNotEmpty) {
                                            return Image.file(
                                              File(snapshot.data!),
                                              fit: BoxFit.cover,
                                            );
                                          } else {
                                            return const Icon(Icons.error);
                                          }
                                        } else {
                                          return Container(
                                            color: Colors.black,
                                          );
                                        }
                                      },
                                    ),
                            ),
                            const Icon(
                              Icons.play_circle_fill,
                              size: 64,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    SizedBox(height: 8),
                    // Row for Likes, Comments, Views, and Save button
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    // Likes
    Row(
      children: [
        IconButton(
          icon: Icon(
            Icons.thumb_up,
            size: 20,
            color: isLiked ? const Color.fromARGB(255, 247, 0, 255) : Colors.grey,
          ),
          onPressed: _toggleLike,
          padding: EdgeInsets.zero,
          constraints: BoxConstraints(),
        ),
        GestureDetector(
          onTap: () async {
            final likesSnapshot = await FirebaseFirestore.instance
                .collection('posts')
                .doc(widget.postId)
                .collection('likes')
                .get();

            final likedUserIds = likesSnapshot.docs.map((doc) => doc.id).toList();

            _showUserList(context, likedUserIds, 'Liked by');
          },
          child: Container(
            margin: EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.5),
                  spreadRadius: 2,
                  blurRadius: 5,
                  offset: Offset(2, 3),
                ),
              ],
            ),
            padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.thumb_up, color: Colors.black, size: 20),
                SizedBox(width: 6),
                LikesCounterWidget(postId: widget.postId),
              ],
            ),
          ),
        ),
      ],
    ),

    // Comments
    GestureDetector(
      onTap: () => _showCommentsList(context, widget.postId),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.5),
              spreadRadius: 2,
              blurRadius: 5,
              offset: Offset(2, 3),
            ),
          ],
        ),
        child: Icon(Icons.comment, color: Colors.black, size: 20),
      ),
    ),

    // Views
    VisibilityDetector(
      key: Key(widget.postId),
      onVisibilityChanged: (VisibilityInfo info) {
        if (info.visibleFraction > 0.5) {
          _checkUserView(); // log view only once
        }
      },
      child: GestureDetector(
        onTap: () async {
          final viewsSnapshot = await FirebaseFirestore.instance
              .collection('posts')
              .doc(widget.postId)
              .collection('views')
              .get();

          final viewedUserIds = viewsSnapshot.docs.map((doc) => doc.id).toList();

          _showUserList(context, viewedUserIds, 'Viewed by');
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.0),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.5),
                spreadRadius: 2,
                blurRadius: 5,
                offset: Offset(2, 3),
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: Row(
            children: [
              Icon(Icons.remove_red_eye, color: Colors.black, size: 20),
              SizedBox(width: 6),
              ViewsCounterWidget(postId: widget.postId),
            ],
          ),
        ),
      ),
    ),
  ],
)

                   
                  ],
                ),
              ),
            ],
          ),
        if (isOffline)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.all(12),
                      color: Colors.red,
                      child: Center(
                        child: Text(
                          "No Internet Connection",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
        ],
      ),
    );
      }
     );
  }

// Function to show a modal with the list of usernames (likes or views)
void _showUserList(BuildContext context, List<String> userIds, String title) async {
  if (userIds.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('No users found!'),
    ));
    return;
  }

  try {
    List<Map<String, dynamic>> userDetails = await Future.wait(userIds.map((userId) async {
      var userDoc = await FirebaseFirestore.instance.collection('Users').doc(userId).get();

      if (userDoc.exists && userDoc.data() != null) {
        return {
          'username': userDoc['username'] ?? 'Unknown User',
          'profilePhotoUrl': userDoc['ProfilePhotoUrl'] as String?,
          'userId': userId,
        };
      } else {
        return {
          'username': 'Unknown User',
          'profilePhotoUrl': null,
          'userId': userId,
        };
      }
    }));

    if (userDetails.isEmpty) {
      userDetails = [
        {'username': 'No usernames found', 'profilePhotoUrl': null, 'userId': ''}
      ];
    }

    // Moved outside so it persists across setState calls
    TextEditingController searchController = TextEditingController();
    List<Map<String, dynamic>> filteredUsers = List.from(userDetails);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return FractionallySizedBox(
              heightFactor: 0.8, // ✅ Changed from 0.9 to 0.75
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Yellow Header
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color.fromARGB(255, 245, 201, 2),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF004e9b),
                      ),
                    ),
                  ),

                  // Search Bar
                  Padding(
                    padding: EdgeInsets.all(10),
                    child: TextField(
                      controller: searchController,
                      onChanged: (value) {
                        setState(() {
                          String query = value.toLowerCase();
                          filteredUsers = userDetails.where((user) {
                            return user['username'].toLowerCase().contains(query);
                          }).toList();
                        });
                      },
                      decoration: InputDecoration(
                        hintText: "Search users...",
                        prefixIcon: Icon(Icons.search, color: Colors.grey),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                  // User List
                  Expanded(
                    child: filteredUsers.isEmpty
                        ? Center(child: Text("No users found!", style: TextStyle(fontSize: 16)))
                        : ListView.separated(
                            itemCount: filteredUsers.length,
                            itemBuilder: (context, index) {
                              var user = filteredUsers[index];
                              String username = user['username'];
                              String? profilePhotoUrl = user['profilePhotoUrl'];
                              String userId = user['userId'];

                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.grey[300],
                                  backgroundImage: profilePhotoUrl != null
                                      ? NetworkImage(profilePhotoUrl)
                                      : null,
                                  child: profilePhotoUrl == null
                                      ? Icon(Icons.person, color: Colors.black)
                                      : null,
                                ),
                                title: Text(
                                  username,
                                  style: TextStyle(fontSize: 16, color: Colors.black),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  icon: Icon(Icons.more_vert, color: Colors.black),
                                  onPressed: () {
                                    _showOptions(context, userId);
                                  },
                                ),
                              );
                            },
                            separatorBuilder: (context, index) {
                              return Divider(color: Color(0xFF004e9b));
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  } catch (e) {
    print('Error fetching user list: $e');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Error loading users!'),
    ));
  }
}

void _showOptions(BuildContext context, String userId) {
  showModalBottomSheet(
    context: context,
    builder: (context) {
      return Wrap(
        children: [
          ListTile(
            leading: Icon(Icons.person, color: Colors.black),
            title: Text('View Profile'),
            onTap: () {
              Navigator.pop(context); // Close the menu
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ReceiverProfilePage(receiverID: userId),
                ),
              );
            },
          ),
        ],
      );
    },
  );
}

  // Function to show a delete confirmation dialog
  void _showDeleteConfirmationDialog(BuildContext context, String postId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Color.fromARGB(255, 245, 201, 2),
          title: Text(
            "Do you want to delete this post?",
            style: TextStyle(
              color: Color(0xFF004e9b),
              fontWeight: FontWeight.bold, // Make text bold
            ),
          ),
          actions: [
            // No button
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: Text(
                  "No",
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            // Yes button
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextButton(
                onPressed: () {
                  _deletePost(context, postId);
                  Navigator.of(context).pop();
                },
                child: Text(
                  "Yes",
                  style: TextStyle(
                    color: Color(0xFF004e9b),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }


void _deletePost(BuildContext context, String postId) async {
  try {
    FirebaseFirestore firestore = FirebaseFirestore.instance;
    FirebaseStorage storage = FirebaseStorage.instance;

    // Get the post data
    DocumentSnapshot postSnapshot = await firestore.collection('posts').doc(postId).get();

    if (!postSnapshot.exists) {
      print("Post not found!");
      return;
    }

    Map<String, dynamic>? postData = postSnapshot.data() as Map<String, dynamic>?;

    if (postData != null) {
      // Delete files from Firebase Storage
      List<String> storageUrls = [];

      if (postData.containsKey('imageUrl') && postData['imageUrl'].isNotEmpty) {
        storageUrls.add(postData['imageUrl']);
      }
      if (postData.containsKey('videoUrl') && postData['videoUrl'].isNotEmpty) {
        storageUrls.add(postData['videoUrl']);
      }
      if (postData.containsKey('pdfUrl') && postData['pdfUrl'].isNotEmpty) {
        storageUrls.add(postData['pdfUrl']);
      }

      for (String url in storageUrls) {
        if (Uri.tryParse(url) != null) {
          try {
            await storage.refFromURL(url).delete();
            print("Deleted file: $url");
          } catch (e) {
            print("Error deleting file: $e");
          }
        }
      }

      // Get user ID from post data
      String userId = postData['userId'];

      // Check if uploadedPostIds exists in user document
      DocumentSnapshot userSnapshot = await firestore.collection('Users').doc(userId).get();
      Map<String, dynamic>? userData = userSnapshot.data() as Map<String, dynamic>?;

      if (userData != null && userData.containsKey('uploadedPostIds')) {
        await firestore.collection('Users').doc(userId).update({
          'uploadedPostIds': FieldValue.arrayRemove([postId])
        });
        print("Removed post ID from user's uploadedPostIds");
      }

      // Delete post from Firestore
      await firestore.collection('posts').doc(postId).delete();
      print("Post deleted successfully");
    }
  } catch (e) {
    print("Error deleting post: $e");
  }
}
}

class PhotosViewerPage extends StatelessWidget {
  final List<String> photos;

  PhotosViewerPage({required this.photos});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF004e9b),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Photos"),
      ),
      body: PhotoViewGallery.builder(
        itemCount: photos.length,
        scrollPhysics: const BouncingScrollPhysics(),
        builder: (context, index) {
          return PhotoViewGalleryPageOptions(
            imageProvider: NetworkImage(photos[index]),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2.5, // Zoom up to 2.5x
            heroAttributes: PhotoViewHeroAttributes(tag: photos[index]),
          );
        },
        backgroundDecoration: const BoxDecoration(color: Colors.black),
        pageController: PageController(), // Enables swiping
      ),
    );
  }
}

class VideoPlayerPage extends StatefulWidget {
  final String videoUrl;

  VideoPlayerPage({required this.videoUrl});

  @override
  _VideoPlayerPageState createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  late VideoPlayerController _videoPlayerController;
  ChewieController? _chewieController;

  @override
  void initState() {
    super.initState();
    // Use VideoPlayerController.networkUrl instead of network
    _videoPlayerController =
        VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
          ..initialize().then((_) {
            setState(() {
              _chewieController = ChewieController(
                videoPlayerController: _videoPlayerController,
                autoPlay: true,
                looping: false, // Set true for looping
                aspectRatio: _videoPlayerController.value.aspectRatio,
                showControls: true,
                materialProgressColors: ChewieProgressColors(
                  playedColor: Colors.blue,
                  handleColor: Colors.white,
                  bufferedColor: Colors.grey,
                  backgroundColor: Colors.black,
                ),
              );
            });
          });
  }

  @override
  void dispose() {
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF004e9b),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Video"),
      ),
      body: Center(
        child: _chewieController != null &&
                _chewieController!.videoPlayerController.value.isInitialized
            ? Chewie(controller: _chewieController!)
            : CircularProgressIndicator(),
      ),
    );
  }
}

String getYouTubeThumbnailUrl(String videoUrl) {
  // Regular expression to extract YouTube video ID from URL
  RegExp regExp = RegExp(
      r"(?:https?:\/\/)?(?:www\.)?(?:youtube|youtu|youtube-nocookie)\.(?:com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?)\/|\S*?[?&]v=)|youtu\.be\/)([a-zA-Z0-9_-]{11})");

  final match = regExp.firstMatch(videoUrl);

  if (match != null && match.groupCount > 0) {
    String videoId = match.group(1)!; // Extract the video ID
    return 'https://img.youtube.com/vi/$videoId/hqdefault.jpg'; // Return the YouTube thumbnail URL
  }

  // Return empty string if no valid YouTube video ID is found
  return '';
}

Future<String?> generateThumbnail(String videoUrl) async {
  final String? thumbPath = await VideoThumbnail.thumbnailFile(
    video: videoUrl,
    thumbnailPath: (await getTemporaryDirectory()).path,
    imageFormat: ImageFormat.PNG,
    maxWidth: 128, // Set max width for the thumbnail
    quality: 75,
  );
  return thumbPath;
}

void _showCommentsList(BuildContext context, String postId) async {
  TextEditingController commentController = TextEditingController();
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  // Stream to listen for real-time updates on the comments
  var commentsStream = FirebaseFirestore.instance
      .collection('posts')
      .doc(postId)
      .collection('comments')
      .orderBy('timestamp', descending: true)
      .snapshots();

  showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) {
    return StatefulBuilder(
      builder: (context, setState) {
        return Padding(
          padding: EdgeInsets.only(
            top: 16.0,
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.75, // *3/4 of the screen height*
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF004e9b), // Updated background color
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color.fromARGB(255, 245, 201, 2),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                    ),
                    child: Text(
                      'Comments',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF004e9b),
                      ),
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder(
                      stream: commentsStream,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return Center(child: CircularProgressIndicator());
                        }
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return Center(
                            child: Text(
                              'No comments yet. Be the first to comment!',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        }

                        var comments = snapshot.data!.docs.map((doc) {
                          return {
                            'commentId': doc.id,
                            'username': doc['username'] ?? 'Unknown User',
                            'comment': doc['comment'] ?? '',
                            'timestamp': doc['timestamp']?.toDate() ?? DateTime.now(),
                            'likesCount': doc['likesCount'] ?? 0,
                            'likedByUsers': List<String>.from(doc['likedByUsers'] ?? []),
                          };
                        }).toList();

                        return ListView.builder(
                          itemCount: comments.length,
                          itemBuilder: (context, index) {
                            var comment = comments[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12.0, vertical: 6.0),
                              child: Container(
                                padding: EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.person,
                                          color: Color(0xFF004e9b),
                                          size: 20,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          comment['username'],
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      comment['comment'],
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.black,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                            comment['likedByUsers']
                                                    .contains(currentUserId)
                                                ? Icons.thumb_up
                                                : Icons.thumb_up_off_alt,
                                            color: comment['likedByUsers']
                                                    .contains(currentUserId)
                                                ? Color.fromARGB(
                                                    255, 245, 201, 2)
                                                : Colors.grey,
                                          ),
                                          onPressed: () async {
                                            await _toggleLikeOnComment(
                                                postId,
                                                comment['commentId'],
                                                currentUserId);
                                          },
                                        ),
                                        Text('${comment['likesCount']}'),
                                        Spacer(),
                                        TextButton.icon(
                                          onPressed: () {
                                            _showReplyInputDialog(
                                                context, postId, comment['commentId']);
                                          },
                                          icon: Icon(Icons.reply,
                                              color: Color(0xFF004e9b)),
                                          label: Text(
                                            'Reply',
                                            style: TextStyle(
                                                color: Color(0xFF004e9b)),
                                          ),
                                        ),
                                      ],
                                    ),
                                    _buildRepliesSection(
                                        context, postId, comment['commentId']),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      children: [
                        Expanded(
  child: Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.5),
          spreadRadius: 2,
          blurRadius: 5,
          offset: Offset(2, 3),
        ),
      ],
    ),
    padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0), // Optional padding inside the box
    child: TextField(
      controller: commentController,
      maxLines: null, // Allows multi-line input
      decoration: InputDecoration(
        hintText: 'Write a comment...',
        border: InputBorder.none, // Removes default border
        isDense: true, // Reduces padding
      ),
    ),
  ),
),

                        IconButton(
                          icon: Icon(
  Icons.send,
  color: Color.fromARGB(255, 245, 201, 2),
),

                          onPressed: () async {
                            String newComment = commentController.text.trim();
                            if (newComment.isNotEmpty) {
                              var userDoc = await FirebaseFirestore.instance
                                  .collection('Users')
                                  .doc(currentUserId)
                                  .get();
                              String username =
                                  userDoc.data()?['username'] ?? 'Unknown User';

                              var commentData = {
                                'username': username,
                                'comment': newComment,
                                'timestamp': FieldValue.serverTimestamp(),
                                'likesCount': 0,
                                'likedByUsers': [],
                              };

                              await FirebaseFirestore.instance
                                  .collection('posts')
                                  .doc(postId)
                                  .collection('comments')
                                  .add(commentData);

                              commentController.clear();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
         ) );
        },
      );
    },
  );
}

Widget _buildRepliesSection(
    BuildContext context, String postId, String commentId) {
  var repliesStream = FirebaseFirestore.instance
      .collection('posts')
      .doc(postId)
      .collection('comments')
      .doc(commentId)
      .collection('replies')
      .orderBy('timestamp', descending: true)
      .snapshots();
final String currentUserId =
        FirebaseAuth.instance.currentUser!.uid; 
  return StreamBuilder(
    stream: repliesStream,
    builder: (context, snapshot) {
      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
        return SizedBox.shrink();
      }

      var replies = snapshot.data!.docs.map((doc) {
        return {
          'replyId': doc.id,
          'username': doc['username'],
          'text': doc['text'],
          'timestamp': doc['timestamp']?.toDate() ?? DateTime.now(),
          'likesCount': doc['likesCount'] ?? 0,
          'likedByUsers': List<String>.from(doc['likedByUsers'] ?? []),
        };
      }).toList();

      return Column(
        children: replies.map((reply) {
          return Padding(
            padding: const EdgeInsets.only(left: 16.0, top: 8.0),
            child: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.person, color: Colors.grey, size: 16),
                      SizedBox(width: 8),
                      Text(
                        reply['username'],
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(reply['text']),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          reply['likedByUsers'].contains(currentUserId)
                              ? Icons.thumb_up
                              : Icons.thumb_up_off_alt,
                          color: reply['likedByUsers'].contains(currentUserId)
                              ? Colors.blue
                              : Colors.grey,
                        ),
                        onPressed: () async {
                          await _toggleLikeOnReply(postId, commentId,
                              reply['replyId'], currentUserId);
                        },
                      ),
                      Text('${reply['likesCount']}'),
                    ],
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      );
    },
  );
}


Future<void> _toggleLikeOnComment(
    String postId, String commentId, String userId) async {
  DocumentReference commentRef = FirebaseFirestore.instance
      .collection('posts')
      .doc(postId)
      .collection('comments')
      .doc(commentId);

  // Fetch the comment document to get the current list of liked users and like count
  var commentDoc = await commentRef.get();
  if (!commentDoc.exists) {
    return;
  }

  List<String> likedByUsers = List<String>.from(commentDoc['likedByUsers'] ?? []);
  int likesCount = commentDoc['likesCount'] ?? 0;

  if (likedByUsers.contains(userId)) {
    // If the user has already liked it, remove their like
    likedByUsers.remove(userId);
    likesCount--;
  } else {
    // If the user hasn't liked it yet, add their like
    likedByUsers.add(userId);
    likesCount++;
  }

  // Update the comment document with the new like count and liked users list
  await commentRef.update({
    'likedByUsers': likedByUsers,
    'likesCount': likesCount,
  });
}


// Function to show the reply input dialog
void _showReplyInputDialog(
    BuildContext context, String postId, String commentId) {
  TextEditingController replyController = TextEditingController();

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text('Reply to comment'),
        content: TextField(
          controller: replyController,
          decoration: InputDecoration(
            hintText: 'Write your reply...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              String replyText = replyController.text.trim();
              if (replyText.isNotEmpty) {
                var userDoc = await FirebaseFirestore.instance
                    .collection('Users')
                    .doc(FirebaseAuth.instance.currentUser!.uid)
                    .get();
                String username = userDoc.data()?['username'] ?? 'Unknown User';

                var replyData = {
                  'username': username,
                  'text': replyText,
                  'timestamp': FieldValue.serverTimestamp(),
                  'likesCount': 0,
                  'likedByUsers': [],
                };

                await FirebaseFirestore.instance
                    .collection('posts')
                    .doc(postId)
                    .collection('comments')
                    .doc(commentId)
                    .collection('replies')
                    .add(replyData);

                Navigator.pop(context);
              }
            },
            child: Text('Reply'),
          ),
        ],
      );
    },
  );
}

Future<void> _toggleLikeOnReply(
    String postId, String commentId, String replyId, String userId) async {
  DocumentReference replyRef = FirebaseFirestore.instance
      .collection('posts')
      .doc(postId)
      .collection('comments')
      .doc(commentId)
      .collection('replies')
      .doc(replyId);

  // Fetch the reply document to get the current list of liked users and like count
  var replyDoc = await replyRef.get();
  if (!replyDoc.exists) {
    return;
  }

  List<String> likedByUsers = List<String>.from(replyDoc['likedByUsers'] ?? []);
  int likesCount = replyDoc['likesCount'] ?? 0;

  // Check if the current user has already liked the reply
  if (likedByUsers.contains(userId)) {
    // If the user has already liked it, remove their like
    likedByUsers.remove(userId);
    likesCount--;
  } else {
    // If the user hasn't liked it yet, add their like
    likedByUsers.add(userId);
    likesCount++;
  }
  await replyRef.update({
    'likedByUsers': likedByUsers,
    'likesCount': likesCount,
 });
}
class LikesCounterWidget extends StatelessWidget {
  final String postId;
  const LikesCounterWidget({required this.postId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('likes')
          .snapshots(),
      builder: (context, snapshot) {
        int count = snapshot.hasData ? snapshot.data!.size : 0;
        return Text('$count likes', style: TextStyle(fontSize: 12));
      },
    );
  }
}
class ViewsCounterWidget extends StatelessWidget {
  final String postId;
  const ViewsCounterWidget({required this.postId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('views')
          .snapshots(),
      builder: (context, snapshot) {
        int count = snapshot.hasData ? snapshot.data!.size : 0;
        return Text('$count views', style: TextStyle(fontSize: 12));
      },
    );
  }
}
class SavedStatusWidget extends StatelessWidget {
  final String currentUserId;
  final String postId;

  const SavedStatusWidget({
    required this.currentUserId,
    required this.postId,
  });

  @override
  Widget build(BuildContext context) {
    final saveDocRef = FirebaseFirestore.instance
        .collection('Users')
        .doc(currentUserId)
        .collection('savedPosts')
        .doc(postId);

    return StreamBuilder<DocumentSnapshot>(
      stream: saveDocRef.snapshots(),
      builder: (context, snapshot) {
        final isSaved = snapshot.data?.exists ?? false;

        return IconButton(
          icon: Icon(
            isSaved ? Icons.bookmark : Icons.bookmark_border,
            size: 24,
            color: isSaved ? const Color.fromARGB(255, 111, 255, 0) : Colors.grey,
          ),
          onPressed: () async {
            if (isSaved) {
              await saveDocRef.delete();
            } else {
              await saveDocRef.set({'savedAt': FieldValue.serverTimestamp()});
            }
          },
        );
      },
    );
  }
}
