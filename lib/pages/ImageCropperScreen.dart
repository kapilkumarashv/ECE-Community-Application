
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:path_provider/path_provider.dart'; // Needed for mobile temp file storage

class ImageCropperScreen extends StatefulWidget {
  final Uint8List imageBytes; // Accept Uint8List directly

  const ImageCropperScreen({Key? key, required this.imageBytes}) : super(key: key);

  @override
  _ImageCropperScreenState createState() => _ImageCropperScreenState();
}

class _ImageCropperScreenState extends State<ImageCropperScreen> {
  final CropController _cropController = CropController();
  Uint8List? _croppedImage;
  bool _isUploading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Edit Profile Photo")),
      body: _isUploading
          ? Center(child: CircularProgressIndicator()) // Show loading indicator during upload
          : _croppedImage == null
              ? Column(
                  children: [
                    Expanded(
                      child: Crop(
                        image: widget.imageBytes, // Directly use Uint8List
                        controller: _cropController,
                        aspectRatio: 1, // Square Crop
                        onCropped: (image) {
                          setState(() {
                            _croppedImage = image;
                          });
                        },
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        try {
                          _cropController.crop();
                        } catch (e) {
                          print("❌ Error cropping image: $e");
                        }
                      },
                      child: Text("Crop Image"),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Expanded(child: Image.memory(_croppedImage!)), // Show cropped image
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context), // Cancel and return
                          child: Text("Cancel"),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            await _uploadAndSetProfilePhoto(); // Upload cropped image
                          },
                          child: Text("Set Profile Photo"),
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }

  /// Upload cropped image to Firebase Storage & update Firestore
  Future<void> _uploadAndSetProfilePhoto() async {
    if (_croppedImage == null || _croppedImage!.lengthInBytes == 0) { 
      print("❌ Error: No cropped image available.");
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      final User? currentUser = FirebaseAuth.instance.currentUser;

      // ❌ If user is not logged in, return early
      if (currentUser == null || currentUser.uid.isEmpty) {
        print("❌ Error: User is not authenticated.");
        setState(() {
          _isUploading = false;
        });
        return;
      }

      // ✅ Reference for Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('uploadedFiles')
          .child('profilephoto')
          .child(currentUser.uid)
          .child('profile.jpg');

      UploadTask uploadTask;

      if (kIsWeb) {
        // ✅ Web: Directly upload Uint8List
        uploadTask = storageRef.putData(_croppedImage!);
      } else {
        // ✅ Mobile: Convert Uint8List to a temporary file before uploading
        final tempFile = await _convertUint8ListToFile(_croppedImage!);
        uploadTask = storageRef.putFile(tempFile);
      }

      // ✅ Wait for upload to complete
      TaskSnapshot snapshot = await uploadTask;
      String imageUrl = await snapshot.ref.getDownloadURL();
      print("🌐 Uploaded Image URL: $imageUrl");

      // ✅ Save URL to Firestore
      await FirebaseFirestore.instance.collection('Users').doc(currentUser.uid).update({
        'ProfilePhotoUrl': imageUrl,
      });

      print("✅ Firestore updated successfully!");

      // ✅ Navigate back to profile page and return image URL
      if (mounted) {
        Navigator.pop(context, imageUrl);
      }
    } catch (e) {
      print("❌ Error uploading image: $e");
      if (mounted) {
        Navigator.pop(context, null); // Return null if upload fails
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  /// Convert Uint8List to a temporary file (for mobile upload)
  Future<File> _convertUint8ListToFile(Uint8List data) async {
    final tempDir = await getTemporaryDirectory();
    final tempFile = File('${tempDir.path}/cropped_profile.jpg');
    await tempFile.writeAsBytes(data);
    return tempFile;
  }
}
