import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'dart:io' show File;
import 'package:flutter/foundation.dart';

/// A widget that displays an image preview from a picked file or web image bytes.
class ImagePreview extends StatelessWidget {
  final XFile? imageFile;
  final Uint8List? webImageBytes;

  const ImagePreview({Key? key, this.imageFile, this.webImageBytes}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (imageFile == null) {
      return Icon(Icons.image, size: 100, color: Colors.grey);
    } else {
      if (kIsWeb && webImageBytes != null) {
        return Image.memory(webImageBytes!, height: 300, fit: BoxFit.cover);
      } else {
        return Image.file(File(imageFile!.path), height: 300, fit: BoxFit.cover);
      }
    }
  }
}
