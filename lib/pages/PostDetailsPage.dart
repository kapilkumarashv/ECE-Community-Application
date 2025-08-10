import 'package:flutter/material.dart';

class PostDetailsPage extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> posts;

  const PostDetailsPage({Key? key, required this.title, required this.posts}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color.fromARGB(255, 245, 201, 2),
      ),
      body: posts.isNotEmpty
          ? ListView.builder(
              itemCount: posts.length,
              itemBuilder: (context, index) {
                final post = posts[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(post['title'] ?? 'Untitled'),
                    subtitle: Text(post['description'] ?? 'No description available'),
                    onTap: () {
                      // Handle post click if needed
                    },
                  ),
                );
              },
            )
          : Center(
              child: Text(
                'No posts available',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ),
    );
  }
}
