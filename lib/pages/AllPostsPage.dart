import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'post_card.dart'; // Import PostCard widget

class AllPostsPage extends StatefulWidget {
  final String receiverID;
  final List<String> uploadedPostIds;

  const AllPostsPage({Key? key, required this.receiverID, required this.uploadedPostIds}) : super(key: key);

  @override
  _AllPostsPageState createState() => _AllPostsPageState();
}

class _AllPostsPageState extends State<AllPostsPage> {
  List<Map<String, dynamic>> _posts = [];

  @override
  void initState() {
    super.initState();
    _fetchPosts();
  }

  Future<void> _fetchPosts() async {
    List<Map<String, dynamic>> fetchedPosts = [];

    for (String postId in widget.uploadedPostIds) {
      try {
        DocumentSnapshot postSnapshot =
            await FirebaseFirestore.instance.collection('posts').doc(postId).get();

        if (postSnapshot.exists) {
          Map<String, dynamic>? post = postSnapshot.data() as Map<String, dynamic>?;

          if (post != null && post['userId'] == widget.receiverID) {
           Map<String, dynamic> formattedPost = {
  'postId': postId,
  'likedByUsers': List<String>.from(post['likedByUsers'] ?? []),
  'viewedByUsers': List<String>.from(post['viewedByUsers'] ?? []),
  'likesCount': post['likesCount'] is int ? post['likesCount'] : 0,
  'viewsCount': post['viewsCount'] is int ? post['viewsCount'] : 0,
  'photosUrls': List<String>.from(post['photosUrls'] ?? []),

  // ✅ Ensure fileUrl and videoUrl are strings, even if missing
  'fileUrl': post['fileUrl']?.toString() ?? '',  
  'videoUrl': post['videoUrl']?.toString() ?? '', 

  'userId': post['userId']?.toString() ?? '',
  'content': post['content']?.toString() ?? '',
};



            print("Fetched Post: $formattedPost"); // Debugging

            fetchedPosts.add(formattedPost);
          }
        }
      } catch (e) {
        print("Error fetching post ($postId): $e");
      }
    }

    setState(() {
      _posts = fetchedPosts;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("All Posts")),
      body: _posts.isEmpty
          ? Center(child: Text("No uploaded posts available"))
          : ListView.builder(
              itemCount: _posts.length,
              itemBuilder: (context, index) {
                final post = _posts[index];

                return PostCard(
  post: post,
  currentUserId: widget.receiverID,
  likedByUsers: post['likedByUsers'] ?? [],
  viewedByUsers: post['viewedByUsers'] ?? [],
  likesCount: post['likesCount'] ?? 0,
  viewsCount: post['viewsCount'] ?? 0,
  likePost: () {}, 
  toggleSavePost: () {}, 
  photosUrls: post['photosUrls'] ?? [],

  // ✅ Ensure Strings are not null
  fileUrl: post['fileUrl'] ?? '',
  videoUrl: post['videoUrl'] ?? '',
);

              },
            ),
    );
  }
}
