
import 'package:cached_network_image/cached_network_image.dart';
import 'package:ece_community_application/pages/post_card.dart';
import 'package:ece_community_application/pages/posts_list_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart'; // Import for viewing PDFs
import 'package:http/http.dart' as http; // For file download
import 'dart:io'; // For file handling
import 'package:path_provider/path_provider.dart'; // For local storage

class ReceiverProfilePage extends StatefulWidget {
  final String receiverID;
  
  const ReceiverProfilePage({Key? key, required this.receiverID})
      : super(key: key);

  @override
  _ReceiverProfilePageState createState() => _ReceiverProfilePageState();
  
} 

class _ReceiverProfilePageState extends State<ReceiverProfilePage> {
  final usersCollection = FirebaseFirestore.instance.collection('Users');
  final postsCollection = FirebaseFirestore.instance.collection('posts'); // Corrected collection name
  String? profilePhotoUrl;
    @override
  void initState() {
    super.initState();
    _fetchProfilePhoto();
  }
  Future<void> _fetchProfilePhoto() async {
  try {
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection('Users')
        .doc(widget.receiverID)
        .get();

    if (userDoc.exists) {
      setState(() {
        profilePhotoUrl = userDoc['ProfilePhotoUrl'] as String?;
      });
    }
  } catch (e) {
    print("Error fetching profile photo: $e");
  }
}

  @override
  Widget build(BuildContext context) {
    final Map<String, List<String>> skillCategories = {
      'Domain': ['Software', 'Hardware'],
      'Software Roles': [
        'Frontend Developer',
        'Backend Developer',
        'Full Stack Developer',
        'DevOps Engineer',
        'Software Architect',
        'Mobile App Developer',
        'Data Scientist',
        'AI/ML Engineer',
        'Cloud Engineer',
        'QA Engineer',
        'Cybersecurity Specialist',
        // Add more roles as needed
      ],
      'Hardware Roles': [
        'Embedded Systems Engineer',
        'IoT Engineer',
        'VLSI Engineer',
        'PCB Designer',
        'Hardware Design Engineer',
        'RF Engineer',
        'FPGA Engineer',
        'Electrical Engineer',
        'Mechatronics Engineer',
        'Maintenance Engineer',
        // Add more roles as needed
      ],
      'Database': [
        'MySQL',
        'PostgreSQL',
        'MongoDB',
        'Oracle Database',
        'Firebase Realtime Database',
        'Microsoft SQL Server',
        'CouchDB',
        'Cassandra',
        'Redis',
        'MariaDB',
        // Add more databases as needed
      ],
      'Coding Languages': [
        'Python',
        'JavaScript',
        'Java',
        'C++',
        'C#',
        'Swift',
        'PHP',
        'Ruby',
        'Go',
        'Rust',
        'Kotlin',
        'Perl',
        'Scala',
        // Add more languages as needed
      ],
      'Development': [
        'App Development',
        'Web Develepment',
        'Game Development',
      ],
      'App Development': [
        'Flutter',
        'React Native',
        'Kotlin',
        'Swift',
        'Xamarin',
        'Java',
        // Add more app development tools/frameworks
      ],
      'Website Development': [
        'HTML',
        'CSS',
        'JavaScript',
        'React',
        'Angular',
        'Vue.js',
        'Django',
        'Laravel',
        'Ruby on Rails',
        'ASP.NET',
        // Add more website development tools/frameworks
      ],
      'Game Development': [
        'Unity',
        'Unreal Engine',
        'Godot',
        'CryEngine',
        'Phaser',
        'GameMaker',
        // Add more game development tools/frameworks
      ],
      'Others': [
        'Marketing',
        'Public Speaking',
        'Technical Writing',
        'Project Management',
        'Team Leadership',
        'Entrepreneurship',
        'Time Management',
        'Critical Thinking',
        'Problem Solving',
        'Adaptability',
        'Creative Thinking',
        // Add more general skills
      ],
      'Area of Interest': [
        'Placements',
        'Entrepreneurship',
        'Higher Studies',
        'Study Abroad',
        'Research and Development',
        'Startups',
        'Innovation',
        'Industry Collaborations',
        'Teaching and Mentorship',
        'Community Engagement',
        // Add more areas of interest
      ],
    };

return Scaffold(
  body: Container(
    decoration: const BoxDecoration(
      image: DecorationImage(
        image: AssetImage('assets/profilepagefinal100.jpg'), // Background image
        fit: BoxFit.cover,
      ),
    ),
    child: Column(


      
      children: [
        // Custom AppBar inside the container
        Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top), // Adjust for status bar
          decoration: const BoxDecoration(
            color: Color(0xFF004e9b), // Dark blue background
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
              const Expanded(
                child: Center(
                  child: Text(
                    "Personal Info",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 48), // To balance the center alignment (same width as IconButton)
            ],
          ),
        ),

        // Body Content
        Expanded(
          child: StreamBuilder<DocumentSnapshot>(
            stream: usersCollection.doc(widget.receiverID).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              } else if (snapshot.hasError) {
                return Center(
                  child: Text("Error: ${snapshot.error}"),
                );
              } else if (!snapshot.hasData || snapshot.data?.data() == null) {
                return const Center(
                  child: Text(
                    "No user data available",
                    style: TextStyle(color: Color.fromARGB(255, 204, 84, 84)),
                  ),
                );
              }
            
final userData = snapshot.data!.data() as Map<String, dynamic>;
final uploadedPostIds = (userData['uploadedPostIds'] as List<dynamic>?)
    ?.whereType<String>() // Ensure only strings are included
    .map((id) => {'id': id}) // Convert each string to a map
    .toList() ?? [];

            // Fetch the profile image URL, username, bio, resume, and certificate from Firestore
            final username =
                userData['username'] as String? ?? 'No Username Available';
            final bio = userData['bio'] as String? ?? 'No Bio Available';
            final resumeUrl = userData['uploadedResumeUrl'] as String?;
            final certificateUrl =
                userData['uploadedCertificateUrl'] as String?;
            final rollNo = userData['rollNo'] as String?; // Fetch roll number
            final userClass = userData['class'] as String?; // Fetch class
            final yearOfStudy = userData['yearOfStudy'] as String?; // Fet
            
          final latestPostId = uploadedPostIds.isNotEmpty ? uploadedPostIds.last : null;

            // Split bio into selected categories based on skillCategories
            final Map<String, List<String>> selectedSkills = {};
            for (var category in skillCategories.entries) {
              final selected =
                  category.value.where((item) => bio.contains(item)).toList();
              if (selected.isNotEmpty) {
                selectedSkills[category.key] = selected;
              }
            }

            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              children: [
                const SizedBox(height: 50),
                // Avatar Section
Center(
  child: Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFF004e9b), width: 4), // Bold blue border
    ),
    child: CircleAvatar(
      radius: 50,
      backgroundColor: Colors.grey.shade300, // Grey placeholder color
      child: profilePhotoUrl != null && profilePhotoUrl!.isNotEmpty
          ? ClipOval(
              child: CachedNetworkImage(
                imageUrl: profilePhotoUrl!,
                width: 100, // Ensure proper size
                height: 100,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: Colors.grey.shade300, // Placeholder remains grey while loading
                ),
                errorWidget: (context, url, error) => const Icon(
                  Icons.error,
                  color: Colors.red, // Error icon if image fails
                  size: 40,
                ),
              ),
            )
          : Text(
              username.isNotEmpty ? username[0].toUpperCase() : "?",
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Color(0xFF004e9b),
              ),
            ),
    ),
  ),
),

                const SizedBox(height: 20),

                // Username
                Text(
                  username,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color.fromARGB(255, 255, 255, 255), // Blue color
                  ),
                ),
                const SizedBox(height: 20),

                //Details
                // Details Section
Container(
  decoration: BoxDecoration(
    color: const Color(0xFF004e9b), // Blue background
    borderRadius: BorderRadius.circular(15), // Curved border
  ),
  padding: const EdgeInsets.all(10),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        "Details",
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white, // White text
        ),
      ),
      const SizedBox(height: 10),
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white, // White background
          borderRadius: BorderRadius.circular(15),
        ),
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                children: [
                  const TextSpan(
                    text: "Roll Number: ",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004e9b), // Blue text
                    ),
                  ),
                  TextSpan(
                    text: rollNo ?? "Not Entered",
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF004e9b), // Blue text
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            RichText(
              text: TextSpan(
                children: [
                  const TextSpan(
                    text: "Class: ",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004e9b), // Blue text
                    ),
                  ),
                  TextSpan(
                    text: userClass ?? "Not Entered",
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF004e9b), // Blue text
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            RichText(
              text: TextSpan(
                children: [
                  const TextSpan(
                    text: "Year of Study: ",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004e9b), // Blue text
                    ),
                  ),
                  TextSpan(
                    text: yearOfStudy ?? "Not Entered",
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF004e9b), // Blue text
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

                const SizedBox(height: 30),

                // Bio Section with Fully Extended White Background
// Bio Section
Container(
  decoration: BoxDecoration(
    color: const Color(0xFF004e9b), // Blue background
    borderRadius: BorderRadius.circular(15), // Curved border
  ),
  padding: const EdgeInsets.all(10),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        "Area Of Interest",
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white, // White text
        ),
      ),
      const SizedBox(height: 10),
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        padding: const EdgeInsets.all(15),
        child: selectedSkills.isNotEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: selectedSkills.entries.map((entry) {
                  final heading = entry.key;
                  final values = entry.value;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF004e9b),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(height: 2, color: Color.fromARGB(255, 245, 201, 2)),
                      const SizedBox(height: 10),
                      ...values.map((skill) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Row(
                              children: [
                                const Icon(Icons.circle, size: 6, color: Color.fromARGB(255, 245, 201, 2)),
                                const SizedBox(width: 8),
                                Text(
                                  skill,
                                  style: const TextStyle(fontSize: 14, color: Color(0xFF004e9b)),
                                ),
                              ],
                            ),
                          )),
                    ],
                  );
                }).toList(),
              )
            : const Center(
                child: Text(
                  "Not Entered",
                  style: TextStyle(fontSize: 14, color: Color(0xFF004e9b)),
                ),
              ),
      ),
    ],
  ),
),


                const SizedBox(height: 30),

                // Resume Section with Fully Extended White Background
                // Resume Section
Container(
  decoration: BoxDecoration(
    color: const Color(0xFF004e9b),
    borderRadius: BorderRadius.circular(15),
  ),
  padding: const EdgeInsets.all(10),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      const Text(
        "Resume",
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      resumeUrl != null
          ? GestureDetector(
              onTap: () => _downloadAndOpenPDF(context, resumeUrl),
              child: const Icon(Icons.remove_red_eye, color: Colors.white),
            )
          : const Text("Not Uploaded", style: TextStyle(color: Colors.white)),
    ],
  ),
),

                const SizedBox(height: 30),
Container(
  decoration: BoxDecoration(
    color: const Color(0xFF004e9b), // Blue background
    borderRadius: BorderRadius.circular(15), // Curved border
  ),
  padding: const EdgeInsets.all(10),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      const Text(
        "Certificate",
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white, // White text
        ),
      ),
      certificateUrl != null && certificateUrl!.isNotEmpty
          ? GestureDetector(
              onTap: () => _downloadAndOpenPDF(context, certificateUrl),
              child: const Icon(Icons.remove_red_eye, color: Colors.white),
            )
          : const Text("Not Uploaded", style: TextStyle(color: Colors.white)),
    ],
  ),
),

const SizedBox(height: 50),
// Uploaded Posts Section
Container(
  decoration: BoxDecoration(
    color: const Color(0xFF004e9b),
    borderRadius: BorderRadius.circular(15),
  ),
  padding: const EdgeInsets.all(10),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        "Uploaded Posts",
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
      ),
      const SizedBox(height: 10),

      uploadedPostIds.isNotEmpty
          ? FutureBuilder<QuerySnapshot>(
              future: FirebaseFirestore.instance
                  .collection('posts')
                  .where(FieldPath.documentId, whereIn: uploadedPostIds.map((post) => post['id']).toList())
                  .orderBy('timestamp', descending: true) // Sort by latest post
                  .limit(1) // Get only the latest post
                  .get(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "No Posts Uploaded",
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  );
                }

                // Get the latest post
                final latestPostData = snapshot.data!.docs.first.data() as Map<String, dynamic>;
                latestPostData['id'] = snapshot.data!.docs.first.id;

                return Column(
                  children: [
                    // Display Latest Post using PostCard
                    PostCard(
                      post: latestPostData,
                      currentUserId: widget.receiverID,
                      likedByUsers: latestPostData['likedBy'] ?? [],
                      viewedByUsers: latestPostData['viewedBy'] ?? [],
                      likesCount: latestPostData['likes'] ?? 0,
                      viewsCount: latestPostData['views'] ?? 0,
                      likePost: () {}, // Implement like logic
                      toggleSavePost: () {}, // Implement save post logic
                      photosUrls: List<String>.from(latestPostData['photosUrls'] ?? []),
                      fileUrl: latestPostData['fileUrl'] ?? '',
                      videoUrl: latestPostData['videoUrl'] ?? '',
                    ),

                    const SizedBox(height: 10),

                    // View Uploaded Posts Button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                          side: const BorderSide(color: Color(0xFF004e9b)),
                        ),
                      ),
                      onPressed: () async {
                        try {
                          final List<String> postIds = uploadedPostIds
                              .map((post) => post['id'] as String)
                              .where((id) => id.isNotEmpty)
                              .toList();

                          if (postIds.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('No valid post IDs found.')),
                            );
                            return;
                          }

                          final postsQuery = await FirebaseFirestore.instance
                              .collection('posts')
                              .where(FieldPath.documentId, whereIn: postIds)
                              .get();

                          final posts = postsQuery.docs.map((doc) {
                            final data = doc.data();
                            data['id'] = doc.id;
                            return data;
                          }).toList();

                          if (posts.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('No posts found.')),
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PostsListPage(
                                  title: 'Uploaded Posts',
                                  posts: posts,
                                  currentUserId: widget.receiverID,
                                ),
                              ),
                            );
                          }
                        } catch (error) {
                          print("Error fetching posts: $error");
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Failed to load posts.')),
                          );
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.post_add, color: Color(0xFF004e9b)),
                          SizedBox(width: 10),
                          Text(
                            "View Uploaded Posts",
                            style: TextStyle(color: Color(0xFF004e9b), fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            )
          : const Center(
              child: Text(
                "No Posts Uploaded",
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
    ],
  ),
),



            ],
          );
        },  
        ),
      ),
      ],
    ),),);
  }

  // Function to download and open the PDF
  Future<void> _downloadAndOpenPDF(BuildContext context, String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      final bytes = response.bodyBytes;

      // Get the app's directory to save the downloaded file
      final dir = await getApplicationDocumentsDirectory();
      final filePath = '${dir.path}/downloaded_file.pdf';

      final file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PDFViewPage(
              filePath:
                  filePath), // Navigate to the PDF Viewer page with the local file path
        ),
      );
    } catch (e) {
      print("Error downloading or opening the file: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error opening the file.')),
      );
    }
  }
}

// PDF Viewer Page widget
class PDFViewPage extends StatelessWidget {
  final String filePath;

  const PDFViewPage({Key? key, required this.filePath}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("View PDF"),
      ),
      body: PDFView(
        filePath: filePath,
      ),
    );
  }
}
