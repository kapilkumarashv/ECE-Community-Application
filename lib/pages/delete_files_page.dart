import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';

class DeleteFilesPage extends StatefulWidget {
  @override
  _DeleteFilesPageState createState() => _DeleteFilesPageState();
}

class _DeleteFilesPageState extends State<DeleteFilesPage> {
  bool _isLoading = false;

  Future<void> _deleteAllFiles() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Set the reference to the storage path where files are stored
      final storageRef = FirebaseStorage.instance.ref().child('uploadedFiles/');
      final listResult = await storageRef.listAll();

      if (listResult.items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No files to delete.')),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Delete all files in the folder
      for (var item in listResult.items) {
        await item.delete();
      }

      // Check if the folder is empty after deletion
      final remainingFiles = await storageRef.listAll();
      if (remainingFiles.items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('All files deleted successfully!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Some files could not be deleted.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting files: $e')),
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
      appBar: AppBar(
        title: Text('Delete Files'),
        backgroundColor: Colors.red,
      ),
      body: Center(
        child: _isLoading
            ? CircularProgressIndicator()
            : ElevatedButton(
                onPressed: _deleteAllFiles,
                child: Text('Delete All Files'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                ),
              ),
      ),
    );
  }
}
