import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'dart:io'; // For File
import 'package:http/http.dart' as http; // For downloading the file
import 'package:path_provider/path_provider.dart'; // For storing the file locally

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
              filePath: localFilePath!,
              enableSwipe: true,
              swipeHorizontal: true,
              autoSpacing: true,
              pageFling: true,
            ),
    );
  }
}
