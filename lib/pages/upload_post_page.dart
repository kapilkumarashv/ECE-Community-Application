import 'dart:io';
import 'package:ece_community_application/pages/kapilai.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';
import 'package:overlay_support/overlay_support.dart';

import 'package:video_player/video_player.dart';

class UploadPostPage extends StatefulWidget {
  @override
  _UploadPostPageState createState() => _UploadPostPageState();
}

class _UploadPostPageState extends State<UploadPostPage> {
  final TextEditingController _descriptionController = TextEditingController();
  List<String> _photosUrls = [];
  String? _videoUrl;
  String? _fileUrl;
  String? _fileType;
  String _username = 'Unknown User';
  bool _isLoading = false;
  List<File> _selectedPhotos = [];
  File? _selectedVideo;
  File? _selectedPDF;
  VideoPlayerController? _videoController;

  bool _isPhotoButtonDisabled = false;
  bool _isVideoButtonDisabled = false;
  bool _isPdfButtonDisabled = false;

  @override
  void initState() {
    super.initState();
    _fetchUsername();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Show popup when the page opens
      _showPopupMessage();
    });
    
  }
    void _showPopupMessage() {
    showSimpleNotification(
      Text(
        'Rewrite with AI',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      background: Colors.black.withOpacity(0.8),
      duration: Duration(seconds: 20),
    );
  }
  Future<void> _fetchUsername() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You need to log in to upload a post.')),
      );
      return;
    }
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .get();
      if (userDoc.exists && userDoc['username'] != null) {
        setState(() {
          _username = userDoc['username'];
        });
      }
    } catch (e) {
      print('Error fetching username from Firestore: $e');
    }
  }

  Future<void> _pickPhotos() async {
    try {
      final pickedFiles = await ImagePicker().pickMultiImage();
      if (pickedFiles.isNotEmpty) {
        setState(() {
          _selectedPhotos.addAll(pickedFiles.map((file) => File(file.path)));
          _fileType = 'photos';
          _isPdfButtonDisabled = true;
          _isVideoButtonDisabled = true;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick photos: $e')),
      );
    }
  }

  Future<void> _pickPDF() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _selectedPDF = File(result.files.single.path!);
          _fileType = 'pdf';
          _isPhotoButtonDisabled = true;
          _isVideoButtonDisabled = true;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick PDF: $e')),
      );
    }
  }

  Future<void> _pickVideo() async {
    try {
      final pickedFile = await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() {
          _selectedVideo = File(pickedFile.path);
          _videoController = VideoPlayerController.file(_selectedVideo!)
            ..initialize().then((_) => setState(() {}));
          _fileType = 'video';
          _isPhotoButtonDisabled = true;
          _isPdfButtonDisabled = true;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick video: $e')),
      );
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _selectedPhotos.removeAt(index);
      if (_selectedPhotos.isEmpty) {
        _fileType = null;
        _isPdfButtonDisabled = false;
        _isVideoButtonDisabled = false;
      }
    });
  }

  void _removePDF() {
    setState(() {
      _selectedPDF = null;
      if (_selectedPhotos.isEmpty && _selectedVideo == null) {
        _fileType = null;
        _isPhotoButtonDisabled = false;
        _isVideoButtonDisabled = false;
      }
    });
  }

  void _removeVideo() {
    setState(() {
      _selectedVideo = null;
      _videoController?.dispose();
      _videoController = null;
      if (_selectedPhotos.isEmpty && _selectedPDF == null) {
        _fileType = null;
        _isPhotoButtonDisabled = false;
        _isPdfButtonDisabled = false;
      }
    });
  }

  Future<void> _confirmAndUploadPost() async {
  if (_descriptionController.text.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Description is required.')),
    );
    return;
  }

  final shouldUpload = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Confirm Upload'),
      content: Text('Are you sure you want to upload this post?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text('Confirm'),
        ),
      ],
    ),
  );

  if (shouldUpload != true) return;

  setState(() {
    _isLoading = true;
  });

  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('You need to log in to upload a post.')),
    );
    return;
  }

  try {
    // Upload photos
    for (File photo in _selectedPhotos) {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('uploadedFiles/${user.uid}/${photo.path.split('/').last}');
      await storageRef.putFile(photo);
      String photoUrl = await storageRef.getDownloadURL();
      _photosUrls.add(photoUrl);
    }

    // Upload video
    if (_selectedVideo != null) {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('uploadedFiles/${user.uid}/${_selectedVideo!.path.split('/').last}');
      await storageRef.putFile(_selectedVideo!);
      _videoUrl = await storageRef.getDownloadURL();
    }

    // Upload PDF
    if (_selectedPDF != null) {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('uploadedFiles/${user.uid}/${_selectedPDF!.path.split('/').last}');
      await storageRef.putFile(_selectedPDF!);
      _fileUrl = await storageRef.getDownloadURL();
    }

    // Create the post
    DocumentReference postRef = await FirebaseFirestore.instance.collection('posts').add({
      'description': _descriptionController.text,
      'photosUrls': _photosUrls,
      'videoUrl': _videoUrl ?? '',
      'fileUrl': _fileUrl ?? '',
      'fileType': _fileType ?? '',
      'timestamp': FieldValue.serverTimestamp(),
      'username': _username,
      'userId': user.uid,
      
    });

    // Get the post ID
    String postId = postRef.id;

    // Add the post ID to the user's document (Users collection)
DocumentReference userRef = FirebaseFirestore.instance.collection('Users').doc(user.uid);
DocumentSnapshot userDoc = await userRef.get();

List<String> uploadedPostIds = [];

if (userDoc.exists && userDoc.data() != null) {
  Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
  if (userData.containsKey('uploadedPostIds')) {
    uploadedPostIds = List<String>.from(userData['uploadedPostIds']);
  }
}

// Insert the new postId at the beginning (ensuring latest post is first)
uploadedPostIds.insert(0, postId);

await userRef.set({
  'uploadedPostIds': uploadedPostIds, 
}, SetOptions(merge: true)); // This ensures the field is created if missing



    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Post uploaded successfully!')),
    );

    Navigator.pop(context);
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error uploading post: $e')),
    );
  } finally {
    setState(() {
      _isLoading = false;
    });
  }
}


  @override
  Widget build(BuildContext context) {
  
    return Scaffold(
      appBar:  AppBar(
        title: Text(
          'Upload Post',
          style: TextStyle(color: Color.fromARGB(255, 245, 201, 2)),
        ),
        iconTheme: IconThemeData(color: Color.fromARGB(255, 245, 201, 2)),
        backgroundColor: const Color(0xFF004e9b),
        actions: [
          IconButton(
            icon: Icon(Icons.send, color: Color.fromARGB(255, 245, 201, 2)),
            onPressed: _confirmAndUploadPost,
          ),
          
        ],
      ),
               
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: 'Description',
                labelStyle: TextStyle(color: const Color(0xFF004e9b)),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Color.fromARGB(255, 245, 201, 2)),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Color.fromARGB(255, 245, 201, 2)),
                ),
              ),
              maxLines: null,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  onPressed: _isPhotoButtonDisabled ? null : _pickPhotos,
                  icon: Icon(Icons.photo, color: Color.fromARGB(255, 245, 201, 2)),
                  iconSize: 40,
                ),
                IconButton(
                  onPressed: _isPdfButtonDisabled ? null : _pickPDF,
                  icon: Icon(Icons.picture_as_pdf, color: Color.fromARGB(255, 245, 201, 2)),
                  iconSize: 40,
                ),
                IconButton(
                  onPressed: _isVideoButtonDisabled ? null : _pickVideo,
                  icon: Icon(Icons.video_library, color: Color.fromARGB(255, 245, 201, 2)),
                  iconSize: 40,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_selectedPhotos.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selectedPhotos.asMap().entries.map((entry) {
                  int index = entry.key;
                  File photo = entry.value;
                  return Stack(
                    children: [
                      Image.file(
                        photo,
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: IconButton(
                          icon: Icon(Icons.close, color: Colors.red),
                          onPressed: () => _removePhoto(index),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            if (_selectedPDF != null)
              ListTile(
                leading: Icon(Icons.picture_as_pdf, color: const Color(0xFF004e9b)),
                title: Text(_selectedPDF!.path.split('/').last),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.visibility, color: const Color(0xFF004e9b)),
                      onPressed: () async {
                        await OpenFile.open(_selectedPDF!.path);
                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: Colors.red),
                      onPressed: _removePDF,
                    ),
                  ],
                ),
              ),
            if (_selectedVideo != null && _videoController != null)
              Column(
                children: [
                  AspectRatio(
                    aspectRatio: _videoController!.value.aspectRatio,
                    child: VideoPlayer(_videoController!),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.red),
                    onPressed: _removeVideo,
                  ),
                ],
              ),
            if (_isLoading)
              Center(
                child: CircularProgressIndicator(),
              ),
          ],
        ),
      ),
            floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Navigate to the AI page when clicked
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ChatScreen()),
          );
        },
        backgroundColor: const Color.fromARGB(255, 0, 0, 0),
        child: Text(
          'AI',
          style: TextStyle(
            color: Color.fromARGB(255, 245, 201, 2),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
