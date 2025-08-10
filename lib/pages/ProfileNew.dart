

import 'package:cached_network_image/cached_network_image.dart';
import 'package:ece_community_application/pages/ImageCropperScreen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:multi_select_flutter/multi_select_flutter.dart';

import 'package:image_picker/image_picker.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  List<String> skills = [
    'C',
    'Embedded and IOT',
    'VLSI',
    'Networking',
    'C++',
    'Java',
    'DSA',
    'Dynamic Programming'
  ];

  List<String> selectedSkills = [];
  bool _isUploading = false;
   String? _profilePhotoUrl;
  final currentUser = FirebaseAuth.instance.currentUser!;
  final usersCollection = FirebaseFirestore.instance.collection('Users');
  String? uploadedResumeUrl;
  String? uploadedCertificateUrl;
   bool isOffline = false;

  // ✅ Declare StreamSubscription properly
  late StreamSubscription connectivitySubscription;
  @override
  void initState() {
    super.initState();
    _fetchUploadedFilesUrl();
    checkInternetConnection();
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

  @override
  void dispose() {
    connectivitySubscription.cancel(); // ✅ Prevents memory leaks
    super.dispose();
  }
  Future<void> _fetchUploadedFilesUrl() async {
    try {
      final docSnapshot = await usersCollection.doc(currentUser.uid).get();
      if (docSnapshot.exists) {
        setState(() {
          uploadedResumeUrl =
              docSnapshot.data()?['uploadedResumeUrl'] as String?;
          uploadedCertificateUrl =
              docSnapshot.data()?['uploadedCertificateUrl'] as String?;
        });
      }
    } catch (e) {
      print("Error fetching uploaded file URLs: $e");
    }
  }

  Future<void> uploadResume() async {
    await _uploadFile(fileType: 'resume');
  }

  Future<void> uploadCertificate() async {
    await _uploadFile(fileType: 'certificate');
  }

  Future<void> _uploadFile({required String fileType}) async {
    try {
      // Step 1: Pick the file
      final pickedFile = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx'],
      );

      if (pickedFile == null) return; // If no file is picked, exit

      // Show "Please wait till uploading..." message and set uploading state
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please wait till uploading..."),
          backgroundColor: Color.fromARGB(255, 245, 201, 2),
          duration: Duration(
              seconds: 5), // Keep the message visible for an extended time
        ),
      );

      setState(() {
        _isUploading = true; // Disable the upload button
      });

      final file = File(pickedFile.files.single.path!);
      final fileName = pickedFile.files.single.name;

      // Step 2: Create a reference in Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('uploadedFiles/$fileType/${currentUser.uid}')
          .child(fileName);

      // Step 3: Upload the file to Firebase Storage
      await storageRef.putFile(file);

      // Step 4: Get the download URL after uploading
      final downloadUrl = await storageRef.getDownloadURL();

      // Step 5: Update Firestore with the download URL
      await usersCollection.doc(currentUser.uid).update({
        fileType == 'resume' ? 'uploadedResumeUrl' : 'uploadedCertificateUrl':
            downloadUrl,
      });

      // Step 6: Update the local state with the new URL for UI update
      setState(() {
        if (fileType == 'resume') {
          uploadedResumeUrl = downloadUrl;
        } else {
          uploadedCertificateUrl = downloadUrl;
        }
        _isUploading = false; // Re-enable buttons after upload is complete
      });

      // Clear the SnackBar after upload completes
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      print(
          "$fileType uploaded and Firestore updated successfully: $downloadUrl");
    } catch (e) {
      print("Error uploading file: $e");
      setState(() {
        _isUploading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading $fileType. Please try again.')),
      );
    }
  }

  Future<void> _downloadAndOpenPDF(BuildContext context, String? url) async {
    if (url != null) {
      try {
        final response = await http.get(Uri.parse(url));
        final bytes = response.bodyBytes;

        final dir = await getApplicationDocumentsDirectory();
        final filePath = '${dir.path}/downloaded_file.pdf';

        final file = File(filePath);
        await file.writeAsBytes(bytes, flush: true);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PDFViewPage(filePath: filePath),
          ),
        );
      } catch (e) {
        print("Error downloading or opening the file: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error opening the file.')),
        );
      }
    } else {
      print("Invalid URL.");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid URL.')),
      );
    }
  }

  Future<void> _deleteFile(String field) async {
    // Proceed with file deletion without confirmation dialog
    await usersCollection.doc(currentUser.uid).update(
        {field: FieldValue.delete()}); // Delete the file URL from Firestore

    setState(() {
      if (field == 'uploadedResumeUrl') {
        uploadedResumeUrl = null; // Update the local state
      } else {
        uploadedCertificateUrl = null; // Update the local state
      }
    });

    // Clear the SnackBar after file deletion
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

Future<void> editFieldUser(String field) async {
  String newValue = '';
  await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Color.fromARGB(255, 245, 201, 2),
      title: Text(
        "Edit $field",
        style:
            TextStyle(color: Color(0xFF004e9b), fontWeight: FontWeight.bold),
      ),
      content: TextField(
        autofocus: true,
        decoration: InputDecoration(hintText: "Enter new $field"),
        onChanged: (value) {
          newValue = value;
        },
      ),
      actions: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white, // White background for the button
            borderRadius: BorderRadius.circular(30), // Round edges
          ),
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              "Cancel",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
          ),
          child: TextButton(
            onPressed: () {
              if (newValue.trim().isNotEmpty) {
                usersCollection.doc(currentUser.uid).update({field: newValue});
              }
              Navigator.of(context).pop();
            },
            child: Text(
              "Save",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}


Future<void> editFieldBio(String field) async {
  if (field == 'bio') {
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

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color.fromARGB(255, 245, 201, 2),
          title: const Text(
            "Edit Bio",
            style: TextStyle(
              color: Color(0xFF004e9b),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              children: skillCategories.entries.map((entry) {
                if (entry.key == 'Roles') {
                  // Nested dropdowns for roles
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Roles",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF004e9b),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...['Software Roles', 'Hardware Roles'].map((subKey) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              subKey,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF0066cc),
                              ),
                            ),
                            MultiSelectDialogField(
        items: skillCategories[subKey]!
            .map((role) => MultiSelectItem(role, role))
            .toList(),
        initialValue: selectedSkills
            .where(skillCategories[subKey]!.contains)
            .toList(),
        title: Text("Select $subKey"),
        buttonText: Text("Choose $subKey"),
        onConfirm: (values) {
          setState(() {
            selectedSkills = [
              ...selectedSkills.where(
                  (skill) => !skillCategories[subKey]!.contains(skill)),
              ...values.cast<String>(),
            ];
          });
        },
        chipDisplay: MultiSelectChipDisplay(
          chipColor: const Color(0xFF004e9b),
          textStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          onTap: (item) {
            setState(() {
              selectedSkills.remove(item);
            });
          },
        ),
      ),
      const SizedBox(height: 10),
    ],
  );
}).toList(),
                    ],
                  );
                } else {
                  // Default handling for other categories
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF004e9b),
                        ),
                      ),
                      MultiSelectDialogField(
                        items: entry.value
                            .map((skill) => MultiSelectItem(skill, skill))
                            .toList(),
                        initialValue: selectedSkills.where(entry.value.contains).toList(),
                        title: Text("Select ${entry.key}"),
                        buttonText: Text("Choose ${entry.key}"),
                        onConfirm: (values) {
                          setState(() {
                            selectedSkills = [
                              ...selectedSkills
                                  .where((skill) => !entry.value.contains(skill)),
                              ...values.cast<String>(),
                            ];
                          });
                        },
                        chipDisplay: MultiSelectChipDisplay(
  chipColor: const Color(0xFF004e9b), // Set chip background color
  textStyle: const TextStyle(
    color: Colors.white, // Set text color to white
    fontWeight: FontWeight.bold, // Optional: make text bold
  ),
  onTap: (item) {
    setState(() {
      selectedSkills.remove(item);
    });
  },
),

                      ),
                      const SizedBox(height: 10),
                    ],
                  );
                }
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                "Cancel",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                if (selectedSkills.isNotEmpty) {
                  final skillsString = selectedSkills.join(', ');
                  usersCollection.doc(currentUser.uid).update({'bio': skillsString});
                }
                Navigator.of(context).pop();
              },
              child: const Text(
                "Save",
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
Widget _buildEditableSection({
  required String title,
  required String field,
  required String value,
}) {
  List<String> yearOptions = ["First", "Second", "Third", "Fourth", "PG", "Faculty"];

  if (field == "yearOfStudy") {
    // Ensure value is in yearOptions, fallback to first option if not
    String selectedValue = yearOptions.contains(value) ? value : yearOptions[0];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF004e9b),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Color.fromARGB(255, 245, 201, 2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButton<String>(
              value: selectedValue, // Use validated value
              isExpanded: true,
              items: yearOptions.map((String option) {
                return DropdownMenuItem<String>(
                  value: option,
                  child: Text(option),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  usersCollection
                      .doc(currentUser.uid)
                      .update({"yearOfStudy": newValue});
                }
              },
              dropdownColor: Colors.white, // Dropdown menu background
              style: const TextStyle(color: Colors.black, fontSize: 16),
              underline: Container(), // Removes the default underline
              icon: const Icon(Icons.arrow_drop_down, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  // Default editable section for other fields
  return Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Color(0xFF004e9b),
          ),
        ),
        const SizedBox(height: 5),
        GestureDetector(
          onTap: () {
            if (field == "bio") {
              editFieldBio(field);
            } else {
              editFieldUser(field);
            }
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Color.fromARGB(255, 245, 201, 2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color.fromARGB(255, 14, 13, 13),
                    ),
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                ),
                const Icon(Icons.edit),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
Future<void> _pickAndUploadImage() async {
  try {
    final picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile == null) {
      print("❌ No image selected");
      return;
    }

    Uint8List imageBytes = await pickedFile.readAsBytes(); // ✅ Convert to Uint8List

    // Navigate to cropping screen and get the uploaded image URL
    String? newImageUrl = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImageCropperScreen(imageBytes: imageBytes),
      ),
    );

    // ✅ If we got a new image URL, update UI
    if (newImageUrl != null && newImageUrl.isNotEmpty) {
      setState(() {
        _profilePhotoUrl = newImageUrl; // ✅ Update profile photo immediately
      });
    } else {
      print("❌ Upload failed, image URL is null.");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to upload image. Please try again.")),
      );
    }
  } catch (e) {
    print("❌ Error selecting image: $e");
  }
}



  // Method to upload cropped image to Firebase Storage





Future<void> _removeProfileImage(BuildContext context) async {
  bool? confirmDelete = await confbox(context);
  if (confirmDelete != true) return; // If the user cancels, do nothing

  try {
    final storageRef = FirebaseStorage.instance
        .ref()
        .child('uploadedFiles')
        .child('profilephoto')
        .child(currentUser.uid)
        .child('profile.jpg');

    await storageRef.delete();
    print("🗑️ Profile image deleted from storage");

    await FirebaseFirestore.instance
        .collection('Users')
        .doc(currentUser.uid)
        .update({'ProfilePhotoUrl': null});
    print("✅ Firestore updated, ProfilePhotoUrl removed");
  } catch (e) {
    print("❌ Error deleting profile image: $e");
  }
}

Future<bool?> confbox(BuildContext context) async {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text("Confirm Deletion"),
      content: Text("Are you sure you want to remove your profile photo?"),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false), // Cancel
          child: Text("Cancel"),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true), // Confirm
          child: Text("Remove"),
        ),
      ],
    ),
  );
}



@override
Widget build(BuildContext context) {
  
  return Scaffold(
    backgroundColor: Color.fromARGB(255, 245, 201, 2),
    body: Stack(
      children: [
        Image.asset(
          'assets/profilemy.jpg',
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
        StreamBuilder<DocumentSnapshot>(
          stream: usersCollection.doc(currentUser.uid).snapshots(),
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
                  style: TextStyle(color: Color.fromARGB(255, 245, 201, 2)),
                ),
              );
            }
            
            final userData = snapshot.data?.data() as Map<String, dynamic>?;
            final String username = userData?['username'] ?? 'User';
            final String? profilePhotoUrl = userData?['ProfilePhotoUrl'];

            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                const SizedBox(height: 100),
                // Avatar and Icon in separate Stack
               Column(
  children: [
GestureDetector(
  onTap: () {
    if (profilePhotoUrl != null && profilePhotoUrl!.isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          child: FutureBuilder(
            future: precacheImage(NetworkImage(profilePhotoUrl!), context),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return SizedBox(
                  width: 300,
                  height: 300,
                  child: Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF004e9b)), // Blue spinner
                      strokeWidth: 3,
                    ),
                  ),
                );
              } else if (snapshot.hasError) {
                return SizedBox(
                  width: 300,
                  height: 300,
                  child: Center(
                    child: Icon(Icons.error, color: Colors.red, size: 50),
                  ),
                );
              } else {
                return Stack(
                  alignment: Alignment.topLeft,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        profilePhotoUrl!,
                        fit: BoxFit.cover,
                        width: 300,
                        height: 300,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white, size: 30),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                );
              }
            },
          ),
        ),
      );
    }
  },
  child: Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: Colors.white, // White border
        width: 4, // Bold border thickness
      ),
    ),
    child: CircleAvatar(
      radius: 50,
      backgroundColor: const Color.fromARGB(255, 245, 201, 2),
      backgroundImage: (profilePhotoUrl ?? "").isNotEmpty
          ? CachedNetworkImageProvider(profilePhotoUrl!)
          : null,
      child: (profilePhotoUrl ?? "").isEmpty
          ? Text(
              userData?['username']?.isNotEmpty == true
                  ? userData!['username'][0].toUpperCase()
                  : currentUser.email![0].toUpperCase(),
              style: const TextStyle(
                fontSize: 40,
                color: Color(0xFF004e9b),
                fontWeight: FontWeight.bold,
              ),
            )
          : null,
    ),
  ),
),

        const SizedBox(height: 10),
    SizedBox(height: 10), // Space between avatar and icon
    GestureDetector(
      onTap: () async {
        if (profilePhotoUrl == null) {
          _pickAndUploadImage();
        } else {
          await _removeProfileImage(context);
        }
      },
      child: Container(
        padding: EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color.fromARGB(255, 0, 0, 0),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          profilePhotoUrl == null ? Icons.camera_alt : Icons.delete,
          color: Colors.blue,
          size: 24,
        ),
      ),
    ),
  ],
),

                const SizedBox(height: 20),
                Text(
                  currentUser.email!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 50),
                const Center(
                  child: Text(
                    "My Details",
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Username Section
                _buildEditableSection(
                  title: "Username",
                  field: "username",
                  value: userData?['username'] ?? 'No Username',
                ),
                const SizedBox(height: 10),
                // Bio Section
                _buildEditableSection(
                  title: "Area Of Interest",
                  field: "bio",
                  value: userData?['bio'] ?? 'No Bio',
                ),
                const SizedBox(height: 20),
                // Class Section
                _buildEditableSection(
                  title: "Class(Eg:ECE A)",
                  field: "class",
                  value: userData?['class'] ?? 'Enter the Class',
                ),
                const SizedBox(height: 10),
                // Year of Study Section
                _buildEditableSection(
                  title: "Year of Study",
                  field: "yearOfStudy",
                  value: userData?['yearOfStudy'] ?? 'Enter the Year of Study',
                ),
                const SizedBox(height: 10),
                // Connections Section
                _buildEditableSection(
                  title: "RollNo(Eg:23EC060)",
                  field: "rollNo",
                  value: userData?['rollNo'] ?? 'Enter the RollNo',
                ),
                const SizedBox(height: 20),
                // Resume Section
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Resume",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF004e9b),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: uploadedResumeUrl == null
                                ? uploadResume
                                : null,
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor:
                                  Color.fromARGB(255, 245, 201, 2),
                            ),
                            child: Text('Upload Resume'),
                          ),
                          const SizedBox(width: 10),
                          Spacer(), // This pushes the icons to the end
                          // View Icon Button
                          IconButton(
                            icon: const Icon(Icons.visibility),
                            onPressed: uploadedResumeUrl != null
                                ? () => _downloadAndOpenPDF(
                                    context, uploadedResumeUrl)
                                : null,
                          ),
                          // Delete Icon Button
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: uploadedResumeUrl != null
                                ? () async {
                                    final shouldDelete =
                                        await _showConfirmDialog(context);
                                    if (shouldDelete) {
                                      await _deleteFile("uploadedResumeUrl");
                                    }
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Certificate Section
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Certificate",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF004e9b),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: uploadedCertificateUrl == null
                                ? uploadCertificate
                                : null,
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor:
                                  Color.fromARGB(255, 245, 201, 2),
                            ),
                            child: Text('Upload Certificate'),
                          ),
                          const SizedBox(width: 10),
                          Spacer(), // This pushes the icons to the end
                          // View Icon Button
                          IconButton(
                            icon: const Icon(Icons.visibility),
                            onPressed: uploadedCertificateUrl != null
                                ? () => _downloadAndOpenPDF(
                                    context, uploadedCertificateUrl)
                                : null,
                          ),
                          // Delete Icon Button
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: uploadedCertificateUrl != null
                                ? () async {
                                    final shouldDelete =
                                        await _showConfirmDialog(context);
                                    if (shouldDelete) {
                                      await _deleteFile(
                                          "uploadedCertificateUrl");
                                    }
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        // Top-right greeting container
StreamBuilder<DocumentSnapshot>(
  stream: usersCollection.doc(currentUser.uid).snapshots(),
  builder: (context, snapshot) {
    if (!snapshot.hasData || snapshot.data?.data() == null) {
      return SizedBox(); // Hide the greeting if there's no data
    }
    final String username = snapshot.data!.get('username') ?? 'No Username';
    return Positioned(
      top: 20,  // Position it near the top
      right: 20,  // Position it near the right
      child: Container(
        decoration: BoxDecoration(

          borderRadius: BorderRadius.circular(22), // Slightly larger than inner border
        ),
        child:Container(
  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
  decoration: BoxDecoration(
    color: Color.fromARGB(255, 0, 0, 0),
    borderRadius: BorderRadius.circular(20),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.9), // ✅ Strong shadow effect
        spreadRadius: 3, // ✅ Expands shadow coverage
        blurRadius: 10, // ✅ Softens the shadow
        offset: Offset(0, 5), // ✅ Moves shadow downward for depth
      ),
    ],
  ),
  child: Text(
    'Hi $username', // Directly display "Hi <username>"
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: Color.fromARGB(255, 245, 201, 2),
    ),
  ),
),

      ),
    );
  },
),
// 🔙 Back Arrow Button - Top Left
Positioned(
  top: 40,
  left: 16,
  child: ClipOval(
    child: Material(
      color: Colors.black.withOpacity(0.7),
      child: InkWell(
        splashColor: Colors.yellowAccent,
        onTap: () {
          Navigator.pop(context); // Navigate back
        },
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
    ),
  ),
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




  Future<bool> _showConfirmDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text(
              "Confirm Deletion",
              style: TextStyle(
                  color: Color(0xFF004e9b), fontWeight: FontWeight.bold),
            ),
            content: const Text("Are you sure you want to delete this file?"),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, false), // Dismiss dialog
                child: const Text(
                  "Cancel",
                  style: TextStyle(
                    color: Color(0xFF004e9b),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, true), // Confirm deletion
                child: const Text(
                  "Delete",
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false; // Return false if dialog is dismissed
  }
}

class PDFViewPage extends StatelessWidget {
  final String filePath;

  const PDFViewPage({Key? key, required this.filePath}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('View PDF'),
      ),
      body: PDFView(
        filePath: filePath,
      ),
  );
  }
}
