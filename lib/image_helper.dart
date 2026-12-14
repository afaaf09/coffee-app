import 'dart:convert';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

class ImageHelper {
  // Picks a photo and returns a small Base64 string (null if cancelled).
  static Future<String?> pickAsBase64({ImageSource source = ImageSource.gallery}) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 600,
      imageQuality: 50,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return base64Encode(bytes);
  }

  // Shows a Base64 string or a normal URL, so the models never need to change.
  static Widget show(String value, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    if (value.isEmpty) {
      return SizedBox(width: width, height: height, child: const Icon(Icons.image_not_supported));
    }
    if (value.startsWith('http')) {
      return Image.network(value, width: width, height: height, fit: fit);
    }
    final Uint8List bytes = base64Decode(value);
    return Image.memory(bytes, width: width, height: height, fit: fit);
  }
}
