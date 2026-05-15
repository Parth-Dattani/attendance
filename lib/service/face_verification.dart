// import 'dart:io';
// import 'dart:math' as math;
//
// import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
// import 'package:image/image.dart' as image_lib;
// import 'package:path_provider/path_provider.dart';
// import 'package:tflite_flutter/tflite_flutter.dart';
//
// /// Face verification using FaceNet TFLite + ML Kit face crop (same idea as
// /// `tensorflow_face_verification` package). Requires [facenet.tflite] in assets.
// class FaceVerification {
//   FaceVerification._internal();
//
//   static FaceVerification? _instance;
//   static late final Interpreter _interpreter;
//
//   static Future<void> init({required String modelPath}) async {
//     try {
//       _interpreter = await Interpreter.fromAsset(modelPath);
//       _instance = FaceVerification._internal();
//     } catch (e) {
//       throw Exception('Failed to load model at "$modelPath": $e');
//     }
//   }
//
//   static bool get isInitialized => _instance != null;
//
//   static FaceVerification get instance {
//     if (!isInitialized) {
//       throw Exception(
//         'FaceVerification not initialized. Call await FaceVerification.init() first.',
//       );
//     }
//     return _instance!;
//   }
//
//   Future<bool> verifySamePerson(
//     File? input1,
//     File? input2, {
//     double threshold = 0.6,
//   }) async {
//     if (input1 == null) {
//       throw Exception('File for input 1 not found.');
//     }
//     if (input2 == null) {
//       throw Exception('File for input 2 not found.');
//     }
//
//     final similarity = await getSimilarityScoreFromFile(input1, input2);
//     return similarity > threshold;
//   }
//
//   Future<double> getSimilarityScoreFromFile(File input1, File input2) async {
//     final results = await Future.wait([
//       extractFaceRegion(input1),
//       extractFaceRegion(input2),
//     ]);
//
//     final face1 = results[0];
//     final face2 = results[1];
//
//     if (face1 == null || face2 == null) {
//       throw Exception('No face detected.');
//     }
//
//     return getSimilarityScoreFromImage(face1, face2);
//   }
//
//   Future<double> getSimilarityScoreFromImage(
//     image_lib.Image image1,
//     image_lib.Image image2,
//   ) async {
//     final embeddings = await Future.wait([
//       extractFaceEmbedding(image1),
//       extractFaceEmbedding(image2),
//     ]);
//
//     return getSimilarityScore(embeddings[0], embeddings[1]);
//   }
//
//   Future<image_lib.Image?> extractFaceRegion(File imageFile) async {
//     final faceDetector = FaceDetector(
//       options: FaceDetectorOptions(performanceMode: FaceDetectorMode.accurate),
//     );
//
//     try {
//       late final InputImage inputImage;
//       if (Platform.isIOS) {
//         final iosImageProcessed = await _bakeImageOrientation(imageFile);
//         if (iosImageProcessed == null) {
//           throw Exception('iOS image orientation processing failed.');
//         }
//         inputImage = InputImage.fromFilePath(iosImageProcessed.path);
//       } else {
//         inputImage = InputImage.fromFile(imageFile);
//       }
//
//       final faces = await faceDetector.processImage(inputImage);
//       if (faces.isEmpty) return null;
//
//       final face = faces.first;
//       final boundingBox = face.boundingBox;
//
//       final bytes = await imageFile.readAsBytes();
//       final originalImage = image_lib.decodeImage(bytes);
//       if (originalImage == null) return null;
//
//       const marginRatio = 0.08;
//       final int x = (boundingBox.left - boundingBox.width * marginRatio)
//           .toInt()
//           .clamp(0, originalImage.width - 1);
//       final int y = (boundingBox.top - boundingBox.height * marginRatio)
//           .toInt()
//           .clamp(0, originalImage.height - 1);
//       final int w = (boundingBox.width * (1 + 2 * marginRatio)).toInt();
//       final int h = (boundingBox.height * (1 + 2 * marginRatio)).toInt();
//
//       int size = math.max(w, h);
//       size = math.min(
//         size,
//         math.min(originalImage.width - x, originalImage.height - y),
//       );
//
//       final cropped = image_lib.copyCrop(
//         originalImage,
//         x: x,
//         y: y,
//         width: size,
//         height: size,
//       );
//       return image_lib.copyResize(cropped, width: 160, height: 160);
//     } finally {
//       await faceDetector.close();
//     }
//   }
//
//   double getSimilarityScore(List<double> a, List<double> b) {
//     double dot = 0.0;
//     double normA = 0.0;
//     double normB = 0.0;
//
//     for (int i = 0; i < a.length; i++) {
//       dot += a[i] * b[i];
//       normA += a[i] * a[i];
//       normB += b[i] * b[i];
//     }
//
//     return dot / (math.sqrt(normA) * math.sqrt(normB));
//   }
//
//   Future<List<double>> extractFaceEmbedding(image_lib.Image image) async {
//     final input = List.generate(
//       1,
//       (_) => List.generate(160, (y) {
//         return List.generate(160, (x) {
//           final pixel = image.getPixel(x, y);
//           final r = (pixel.r.toDouble() - 127.5) / 127.5;
//           final g = (pixel.g.toDouble() - 127.5) / 127.5;
//           final b = (pixel.b.toDouble() - 127.5) / 127.5;
//           return [r, g, b];
//         });
//       }),
//     );
//
//     final output = List.filled(128, 0.0).reshape([1, 128]);
//     _interpreter.run(input, output);
//
//     return List<double>.from(output[0] as List);
//   }
//
//   Future<File?> _bakeImageOrientation(File pickedFile) async {
//     if (!Platform.isIOS) return null;
//
//     final directory = await getApplicationDocumentsDirectory();
//     final filename = DateTime.now().millisecondsSinceEpoch.toString();
//
//     final capturedImage = image_lib.decodeImage(await pickedFile.readAsBytes());
//     if (capturedImage == null) return null;
//
//     final orientedImage = image_lib.bakeOrientation(capturedImage);
//     return File('${directory.path}/$filename').writeAsBytes(
//       image_lib.encodeJpg(orientedImage),
//     );
//   }
// }
