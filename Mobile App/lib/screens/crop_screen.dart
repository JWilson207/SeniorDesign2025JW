import 'dart:typed_data';
import 'dart:ui' as ui; // For ui.Image and converting to ByteData
import 'package:flutter/material.dart';
import 'package:crop/crop.dart';
import '../services/api_service.dart';
import 'keywords_screen.dart';

class CropScreen extends StatefulWidget {
  final Uint8List imageData;

  const CropScreen({Key? key, required this.imageData}) : super(key: key);

  @override
  _CropScreenState createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> {
  final CropController _controller = CropController();

  /// Crops the image and converts it to PNG bytes.
  Future<Uint8List?> _cropImage() async {
    // The crop package's crop() method returns a dart:ui Image.
    ui.Image? croppedUiImage = await _controller.crop();
    if (croppedUiImage == null) return null;

    // Convert the ui.Image to ByteData in PNG format.
    final ByteData? byteData =
        await croppedUiImage.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;
    return byteData.buffer.asUint8List();
  }

  /// Called when the user presses "Done". Crops the image, uploads it, and navigates.
  Future<void> _onDone() async {
    try {
      Uint8List? croppedData = await _cropImage();
      if (croppedData != null) {
        debugPrint("Cropped image bytes length: ${croppedData.length}");
        // Immediately upload the cropped image bytes.
        final response = await ApiService.uploadImageBytes(croppedData);
        debugPrint("Upload response: $response");
        // Navigate to KeywordsScreen with the returned data.
        Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (context) =>
                KeywordsScreen(webEntities: response['data']['web_entities'])));
      } else {
        debugPrint("Cropped image data is null");
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint("Error during crop/upload: $e");
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error processing image: $e')));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Crop Image to Square'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Crop(
              controller: _controller,
              // Instead of 'image', use 'child' to display your image.
              child: Image.memory(widget.imageData, fit: BoxFit.contain),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed: _onDone,
              child: Text('Done'),
            ),
          ),
        ],
      ),
    );
  }
}
