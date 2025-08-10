import 'package:flutter/material.dart';
import 'post_card.dart';

class PostsListPage extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> posts;
  final String currentUserId;

  PostsListPage({
    required this.title,
    required this.posts,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF004e9b), // Set full-page background
      appBar: AppBar(
        backgroundColor: Color(0xFF004e9b),
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white), // Back arrow color
        title: Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: posts.isEmpty
          ? Center(
              child: Text(
                'No posts available.',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white, // Text color to match dark background
                ),
              ),
            )
          : ListView.builder(
              padding: EdgeInsets.only(bottom: 16), // Optional: for spacing
              itemCount: posts.length,
              itemBuilder: (context, index) {
                final post = posts[index];
                final likedByUsers = List<String>.from(post['likedByUsers'] ?? []);
                final viewedByUsers = List<String>.from(post['viewedByUsers'] ?? []);
                final likesCount = post['likesCount'] ?? 0;
                final viewsCount = post['viewsCount'] ?? 0;
                final photosUrls = List<String>.from(post['photosUrls'] ?? []);
                String fileUrl = post['fileUrl'] ?? '';
                String videoUrl = post['videoUrl'] ?? '';

                void _likePost() {
                  // Add your like post logic here
                }

                void _toggleSavePost() {
                  // Add your toggle save post logic here
                }

                return PostCard(
                  post: post,
                  currentUserId: currentUserId,
                  likedByUsers: likedByUsers,
                  viewedByUsers: viewedByUsers,
                  likesCount: likesCount,
                  viewsCount: viewsCount,
                  likePost: _likePost,
                  toggleSavePost: _toggleSavePost,
                  photosUrls: photosUrls,
                  fileUrl: fileUrl,
                  videoUrl: videoUrl,
                );
              },
            ),
    );
  }
}
