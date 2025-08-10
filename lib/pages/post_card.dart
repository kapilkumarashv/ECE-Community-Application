import 'dart:io';
import 'package:ece_community_application/pages/receiver_profile_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:http/http.dart' as http; // For downloading the file
import 'package:path_provider/path_provider.dart';
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

class PostCard extends StatefulWidget {
  final Map<String, dynamic> post;
  final String currentUserId;
  final List<String> likedByUsers;
  final List<String> viewedByUsers;
  final int likesCount;
  final int viewsCount;
  final VoidCallback likePost; // ✅ Add this back
  final VoidCallback toggleSavePost;
  final List<String> photosUrls;
  final String fileUrl;
  final String videoUrl;

const PostCard({
  required this.post,
  required this.currentUserId,
  required this.likedByUsers,
  required this.viewedByUsers,
  required this.likesCount,
  required this.viewsCount,
  required this.likePost,
  required this.toggleSavePost,
  this.photosUrls = const [],
  this.fileUrl = '',  // Ensure default empty string
  this.videoUrl = '', // Ensure default empty string
});


  @override
  _PostCardState createState() => _PostCardState();
}



class _PostCardState extends State<PostCard> {
  late List<String> likedByUsers;
  late int likesCount;
  List<String> savedPostIds = [];
  @override
  void initState() {
    super.initState();
    likedByUsers = List.from(widget.likedByUsers);
    likesCount = widget.likesCount;
  }

  /// **Handles Like/Unlike Post**
  void _likePost() async {
    final postRef = FirebaseFirestore.instance.collection('posts').doc(widget.post['id']);

    setState(() {
      if (likedByUsers.contains(widget.currentUserId)) {
        likedByUsers.remove(widget.currentUserId);
        likesCount--;
      } else {
        likedByUsers.add(widget.currentUserId);
        likesCount++;
      }
    });

    await postRef.update({
      'likesCount': likesCount,
      'likedByUsers': likedByUsers,
    });
  }
    
  @override
  Widget build(BuildContext context) {
    final postDate = widget.post['timestamp']?.toDate() ?? DateTime.now();
    final fileType = widget.post['fileType'] ?? 'unknown';
    final description = widget.post['description'] ?? 'No description available';
    final username = widget.post['username'] ?? 'Unknown User';
    final String postId = widget.post['id'];
    void _toggleSavePost() async {
    if (savedPostIds.contains(postId)) {
      savedPostIds.remove(postId);
    } else {
      savedPostIds.add(postId);
    }

    // Update the Firestore document for the user
    await FirebaseFirestore.instance
        .collection('Users')
        .doc(widget.currentUserId)
        .update({
      'savedPostIds': savedPostIds,
    });

    setState(() {}); // Refresh the UI after toggling
  }
    return Card(
      margin: const EdgeInsets.all(8.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(color: Color.fromARGB(255, 245, 201, 2)),
            ),
          ),
          
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PostHeader(postDate: postDate, username: username),
              _PostContent(
                description: description,
                fileType: fileType,
                photosUrls: widget.photosUrls,
                fileUrl: widget.fileUrl,
                videoUrl: widget.videoUrl,
              ),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        /// **Updated Like Button**
                        IconButton(
                          icon: Icon(
                            Icons.thumb_up,
                            size: 20,
                            color: likedByUsers.contains(widget.currentUserId)
                                ? Colors.blue
                                : Colors.grey,
                          ),
                          onPressed: _likePost, // Uses updated function
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(),
                        ),
                        SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            _showUserList(context, likedByUsers, 'Liked by');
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
                            child: Text(
                              '$likesCount Likes',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        GestureDetector(
                          onTap: () {
                            _showCommentsList(context, postId);
                          },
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
                            child: Icon(
                              Icons.comment,
                              color: Colors.black,
                              size: 20,
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        GestureDetector(
                          onTap: () {
                            _showUserList(context, widget.viewedByUsers, 'Viewed by');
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
                                Icon(
                                  Icons.remove_red_eye,
                                  color: Colors.black,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  '${widget.viewsCount} Views',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (widget.currentUserId == widget.post['userId'])
                Align(
                  alignment: Alignment.bottomRight,
                  child: IconButton(
                    icon: Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      _showDeleteConfirmationDialog(context, widget.post['id']);
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

   void _showUserList(BuildContext context, List<String> userIds, String title) async {
  if (userIds.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('No users found!'),
    ));
    return;
  }

  try {
    // Fetch user details concurrently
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

    // Show the modal bottom sheet (Limited to 50% height)
    showModalBottomSheet(
      context: context,
      isScrollControlled: false, // Keep it at 50% height
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        TextEditingController searchController = TextEditingController();
        List<Map<String, dynamic>> filteredUsers = List.from(userDetails);

        return StatefulBuilder(
          builder: (context, setState) {
            return FractionallySizedBox(
              heightFactor: 0.6, // ✅ Limits height to 50% of the screen
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Full-width yellow header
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
  void _showDeleteConfirmationDialog(BuildContext context, String postId) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text('Delete Post'),
        content: Text('Are you sure you want to delete this post?'),
        actions: <Widget>[
          TextButton(
            child: Text('Cancel'),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          TextButton(
            child: Text('Delete'),
            onPressed: () async {
              // Delete the post from Firestore
              await FirebaseFirestore.instance.collection('posts').doc(postId).delete();

              // Close the dialog
              Navigator.of(context).pop();

              // Navigate back to the homepage (pop the current page off the stack)
              Navigator.of(context).pop();
            },
          ),
        ],
      );
    },
  );
}
}


class _PostHeader extends StatelessWidget {
  final DateTime postDate;
  final String username;

  const _PostHeader({required this.postDate, required this.username});

  String _formatTime(DateTime dateTime) {
    return DateFormat('hh:mm a').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Posted on ${postDate.day}/${postDate.month}/${postDate.year} at ${_formatTime(postDate)}",
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            "Posted by $username",
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF004e9b)),
          ),
        ],
      ),
    );
  }
}

class _PostContent extends StatelessWidget {
  final String description;
  final String fileType;
  final String fileUrl;
  final List<String> photosUrls;
  final String videoUrl; 

const _PostContent({
    this.description = "No description available", // ✅ Default placeholder
    this.fileType = "", // ✅ Default empty string
    this.fileUrl = "", // ✅ Default empty string to avoid null error
    this.photosUrls = const [], // ✅ Default empty list
    this.videoUrl = "", // ✅ Default empty string
  });


  @override
  Widget build(BuildContext context) {
    
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (description.isNotEmpty)
            Text(
              description,
              style: TextStyle(fontSize: 16, color: Colors.black),
            ),
          SizedBox(height: 10),
          // Use the buildPostCard method to handle file type display
          buildPostCard(context, fileType, fileUrl, photosUrls, videoUrl),
        ],
      ),
    );
  }
}
Widget buildPostCard(BuildContext context, String fileType, String fileUrl, List<String> photosUrls, String videoUrl) {
  
  return Container(
  margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // File Type Handling (PDF, Photo, Video)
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
   if(fileType == 'pdf' && fileUrl.isNotEmpty)

  GestureDetector(
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PDFViewerPage(pdfUrl:fileUrl),
        ),
      );
    },
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(16),
          color: Colors.grey[200],
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.picture_as_pdf, color: Colors.red, size: 64),
              SizedBox(height: 8),
              Text("View PDF", style: TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ],
    ),
  )
      ],
    ),
  );
} 


class PhotosViewerPage extends StatelessWidget {
  final List<String> photos;

  PhotosViewerPage({required this.photos});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF004e9b),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Photos"),
      ),
      body: PageView.builder(
        itemCount: photos.length,
        itemBuilder: (context, index) {
          return Center(
            child: Image.network(
              photos[index],
              fit: BoxFit.contain,
            ),
          );
        },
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
class PDFViewScreen extends StatefulWidget {
  final String url;

  const PDFViewScreen({required this.url, Key? key}) : super(key: key);

  @override
  _PDFViewScreenState createState() => _PDFViewScreenState();
}

class _PDFViewScreenState extends State<PDFViewScreen> {
  String? localFilePath;

  @override
  void initState() {
    super.initState();
    _downloadAndSavePDF();
  }

  Future<void> _downloadAndSavePDF() async {
    try {
      // Get the directory to save the file
      final directory = await getTemporaryDirectory();
      final filePath = '${directory.path}/temp.pdf';

      // Download the PDF from the URL
      final response = await http.get(Uri.parse(widget.url));

      // Save the file locally
      final file = File(filePath);
      await file.writeAsBytes(response.bodyBytes);

      // Update the state with the local file path
      setState(() {
        localFilePath = filePath;
      });
    } catch (e) {
      print('Error downloading PDF: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Viewer'),
      ),
      body: localFilePath == null
          ? Center(child: CircularProgressIndicator()) // Show a loading spinner while downloading
          : PDFView(
              filePath: localFilePath!,  // Use the local file path after downloading
              enableSwipe: true,
              swipeHorizontal: true,
              autoSpacing: true,
              pageFling: true,
            ),
    );
  }
}

class PDFViewerPage extends StatelessWidget {
  final String pdfUrl;

  PDFViewerPage({required this.pdfUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF004e9b),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("PDF Viewer"),
      ),
      body: PDFView(
        filePath: pdfUrl,  // This assumes the URL is a file path, you may need to download if it's a network URL
      ),
    );
  }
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
          );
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
