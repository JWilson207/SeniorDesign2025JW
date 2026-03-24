import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'dart:io' show File;
import 'package:path_provider/path_provider.dart';
import '../services/api_service.dart';
import '../widgets/image_preview.dart';
import '../widgets/record_collection_button.dart';
import 'keywords_screen.dart';
import 'crop_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  XFile? _imageFile;
  Uint8List? _webImageBytes;
  bool _uploading = false;
  String _jsonResponse = "";
  final ImagePicker picker = ImagePicker();

  // Launch camera, then push CropScreen.
  Future<void> _takePhoto() async {
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CropScreen(imageData: bytes),
        ),
      );
      // Optionally refresh your UI or display a success message.
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No image captured.')),
      );
    }
  }

  // Launch gallery, then push CropScreen.
  Future<void> _pickFromGallery() async {
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CropScreen(imageData: bytes),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No image selected.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            InkWell(
              onTap: () {
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/', (route) => false);
              },
              child: Image.asset('assets/images/image.png', height: 32),
            ),
            SizedBox(width: 8),
            Text('Jump Box Music Finder'),
          ],
        ),
        actions: [RecordCollectionButton()],
      ),
      body: Center(
        child: _uploading
            ? CircularProgressIndicator()
            : SingleChildScrollView(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Optionally show a preview or any other information.
                    Card(
                      color: Colors.grey[850],
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: ImagePreview(
                          imageFile: _imageFile,
                          webImageBytes: _webImageBytes,
                        ),
                      ),
                    ),
                    SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _takePhoto,
                            icon: Icon(Icons.camera_alt),
                            label: Text('Take Photo'),
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _pickFromGallery,
                            icon: Icon(Icons.photo_library),
                            label: Text('Gallery'),
                            style: ElevatedButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                    if (_jsonResponse.isNotEmpty)
                      Container(
                        padding: EdgeInsets.all(16.0),
                        color: Colors.grey.shade800,
                        child: SingleChildScrollView(
                          child: Text(_jsonResponse,
                              style: TextStyle(color: Colors.white)),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
