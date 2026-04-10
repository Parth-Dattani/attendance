import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constant/cloudinary_config.dart';

/// Unsigned upload (preset must allow unsigned uploads in Cloudinary console).
Future<String> uploadImageToCloudinary(File file) async {
  final cloud = CloudinaryConfig.cloudName;
  final preset = CloudinaryConfig.uploadPreset;
  if (cloud.isEmpty || preset.isEmpty) {
    throw StateError('Set CloudinaryConfig.cloudName and uploadPreset.');
  }

  final uri = Uri.parse('https://api.cloudinary.com/v1_1/$cloud/image/upload');
  final request = http.MultipartRequest('POST', uri);
  request.fields['upload_preset'] = preset;
  request.files.add(await http.MultipartFile.fromPath('file', file.path));

  final streamed = await request.send();
  final response = await http.Response.fromStream(streamed);
  if (response.statusCode != 200) {
    throw Exception(
      'Cloudinary upload failed (${response.statusCode}): ${response.body}',
    );
  }

  final map = jsonDecode(response.body) as Map<String, dynamic>;
  final url = map['secure_url'] as String?;
  if (url == null || url.isEmpty) {
    throw Exception('Cloudinary response missing secure_url');
  }
  return url;
}
