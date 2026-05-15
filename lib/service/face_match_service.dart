// import 'dart:io';
// import 'dart:math' as math;
//
// import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
// import 'package:http/http.dart' as http;
// import 'package:image/image.dart' as img;
// import 'package:path_provider/path_provider.dart';
// import 'package:tflite_flutter/tflite_flutter.dart';
//
// /// FaceNet (TFLite) 128-D embeddings + L2 distance vs stored reference.
// ///
// /// Pipeline: EXIF orientation → ML Kit (accurate + landmarks) → optional roll deskew
// /// → square crop (nose-centered when landmarks exist) → 160² RGB normalized for FaceNet.
// class FaceMatchService {
//   FaceMatchService._();
//
//   static const String _modelAsset = 'assets/models/facenet.tflite';
//
//   /// Match if Euclidean distance between **L2-normalized** 128-d embeddings is below this.
//   /// (As in common FaceNet-style verification; tune if needed.)
//   static const double embeddingMatchMaxL2Distance = 0.4;
//
//   static Interpreter? _interpreter;
//
//   static Future<void> _ensureInterpreter() async {
//     if (_interpreter != null) return;
//     try {
//       _interpreter = await Interpreter.fromAsset(_modelAsset);
//     } catch (e) {
//       throw StateError(
//         'Face model missing. Add assets/models/facenet.tflite (see assets/models/README.txt). $e',
//       );
//     }
//   }
//
//   /// Public: compute embedding for Firestore or API face registration flows.
//   static Future<List<double>> embeddingFromFile(File imageFile) async {
//     await _ensureInterpreter();
//     final vec = await _embeddingFromFileRaw(imageFile);
//     return _l2Normalize(vec);
//   }
//
//   /// Like [embeddingFromFile] but returns null when detection or the model fails (e.g. kiosk polling).
//   static Future<List<double>?> embeddingFromFileSafe(File imageFile) async {
//     try {
//       return await embeddingFromFile(imageFile);
//     } catch (_) {
//       return null;
//     }
//   }
//
//   /// Closest registered employee if L2 distance is under [embeddingMatchMaxL2Distance].
//   static ({String uid, String name})? bestEmployeeMatch({
//     required List<double> capturedNormalized128,
//     required List<({String uid, String name, List<double> embedding})> candidates,
//   }) {
//     if (capturedNormalized128.length != 128) return null;
//     final a = _l2Normalize(List<double>.from(capturedNormalized128));
//     ({String uid, String name})? best;
//     var bestDist = double.infinity;
//     for (final c in candidates) {
//       if (c.embedding.length != 128) continue;
//       final b = _l2Normalize(List<double>.from(c.embedding));
//       final d = _euclidean(a, b);
//       if (d < bestDist) {
//         bestDist = d;
//         best = (uid: c.uid, name: c.name);
//       }
//     }
//     if (best == null || bestDist >= embeddingMatchMaxL2Distance) return null;
//     return best;
//   }
//
//   /// Compare live capture to [registeredEmbedding] from Firestore (128 doubles, any scale).
//   static Future<bool> matchCapturedToRegisteredEmbedding({
//     required File capturedImageFile,
//     required List<double> registeredEmbedding,
//   }) async {
//     await _ensureInterpreter();
//     if (registeredEmbedding.length != 128) {
//       throw StateError('Invalid stored face embedding.');
//     }
//     final cap = await _embeddingFromFileRaw(capturedImageFile);
//     final a = _l2Normalize(List<double>.from(registeredEmbedding));
//     final b = _l2Normalize(cap);
//     return _euclidean(a, b) < embeddingMatchMaxL2Distance;
//   }
//
//   /// Legacy: no [faceEmbedding] in Firestore — compare both photos via URL + TFLite.
//   static Future<bool> registeredFaceMatches({
//     required File capturedImageFile,
//     required String registeredImageUrl,
//   }) async {
//     await _ensureInterpreter();
//     final refFile = await _downloadImageToTempFile(registeredImageUrl);
//     try {
//       final ref = _l2Normalize(await _embeddingFromFileRaw(refFile));
//       final cap = _l2Normalize(await _embeddingFromFileRaw(capturedImageFile));
//       return _euclidean(ref, cap) < embeddingMatchMaxL2Distance;
//     } finally {
//       try {
//         await refFile.delete();
//       } catch (_) {}
//     }
//   }
//
//   /// L2 distance between two 128-D vectors after L2-normalizing each (same rule as [bestEmployeeMatch]).
//   static double l2DistanceBetweenNormalized128(List<double> a, List<double> b) {
//     if (a.length != 128 || b.length != 128) return double.infinity;
//     return _euclidean(
//       _l2Normalize(List<double>.from(a)),
//       _l2Normalize(List<double>.from(b)),
//     );
//   }
//
//   static List<double> _l2Normalize(List<double> v) {
//     double s = 0;
//     for (final x in v) {
//       s += x * x;
//     }
//     s = math.sqrt(s);
//     if (s == 0) return List<double>.from(v);
//     return v.map((x) => x / s).toList();
//   }
//
//   static double _euclidean(List<double> a, List<double> b) {
//     double sum = 0;
//     for (var i = 0; i < a.length; i++) {
//       final d = a[i] - b[i];
//       sum += d * d;
//     }
//     return math.sqrt(sum);
//   }
//
//   static Future<File> _downloadImageToTempFile(String url) async {
//     final uri = Uri.tryParse(url);
//     if (uri == null || !uri.hasScheme) {
//       throw ArgumentError('Invalid image URL');
//     }
//     final response = await http.get(uri);
//     if (response.statusCode != 200) {
//       throw Exception(
//         'Could not load registered photo (HTTP ${response.statusCode})',
//       );
//     }
//     final dir = await getTemporaryDirectory();
//     final file = File(
//       '${dir.path}/registered_face_${DateTime.now().millisecondsSinceEpoch}.jpg',
//     );
//     await file.writeAsBytes(response.bodyBytes, flush: true);
//     return file;
//   }
//
//   static Future<img.Image> _decodeForMlAndCrop(File imageFile) async {
//     final bytes = await imageFile.readAsBytes();
//     var decoded = img.decodeImage(bytes);
//     if (decoded == null) {
//       throw StateError('Could not read image.');
//     }
//     decoded = img.bakeOrientation(decoded);
//     return decoded;
//   }
//
//   /// Margin around the face box (similar order of magnitude to many FaceNet / face-api crops).
//   static const double _kFaceCropMarginRatio = 0.32;
//
//   static Future<List<double>> _embeddingFromFileRaw(File imageFile) async {
//     var decoded = await _decodeForMlAndCrop(imageFile);
//     var face = await _detectSingleFaceInDecoded(decoded);
//     var roll = face.headEulerAngleZ;
//     if (roll != null && roll.abs() > 1.5) {
//       decoded = img.copyRotate(decoded, angle: -roll);
//       face = await _detectSingleFaceInDecoded(decoded);
//       roll = face.headEulerAngleZ;
//       if (roll != null && roll.abs() > 22) {
//         throw StateError('Keep your head level and facing the camera.');
//       }
//     }
//     final cropped = _squareCropFaceTo160(decoded, face);
//     if (cropped == null) {
//       throw StateError('Face crop failed. Move closer and retry.');
//     }
//     return _runEmbedding(cropped);
//   }
//
//   static Future<Face> _detectSingleFaceInDecoded(img.Image decoded) async {
//     final dir = await getTemporaryDirectory();
//     final tmp = File(
//       '${dir.path}/ml_face_${DateTime.now().millisecondsSinceEpoch}.jpg',
//     );
//     await tmp.writeAsBytes(img.encodeJpg(decoded));
//
//     final detector = FaceDetector(
//       options: FaceDetectorOptions(
//         performanceMode: FaceDetectorMode.accurate,
//         enableLandmarks: true,
//         enableContours: false,
//         enableClassification: false,
//         enableTracking: false,
//       ),
//     );
//     try {
//       final input = InputImage.fromFilePath(tmp.path);
//       final faces = await detector.processImage(input);
//       if (faces.isEmpty) throw StateError('No face detected.');
//       if (faces.length > 1) {
//         throw StateError(
//           'Only one person should be in the frame. Ask others to step away.',
//         );
//       }
//       final face = faces.first;
//       final yaw = (face.headEulerAngleY ?? 0).abs();
//       final roll = (face.headEulerAngleZ ?? 0).abs();
//       if (yaw > 24 || roll > 24) {
//         throw StateError('Keep your face straight and centered.');
//       }
//       return face;
//     } finally {
//       await detector.close();
//       try {
//         await tmp.delete();
//       } catch (_) {}
//     }
//   }
//
//   /// Square crop centered on nose (if ML Kit landmarks exist) else bbox center — then 160².
//   static img.Image? _squareCropFaceTo160(img.Image original, Face face) {
//     final bb = face.boundingBox;
//     final nose = face.landmarks[FaceLandmarkType.noseBase];
//     final double cx =
//         (nose?.position.x ?? (bb.left + bb.width / 2)).toDouble();
//     final double cy =
//         (nose?.position.y ?? (bb.top + bb.height / 2)).toDouble();
//     final double base = math.max(bb.width, bb.height);
//     final double side = base * (1 + 2 * _kFaceCropMarginRatio);
//     if (side < 32) return null;
//
//     var x0 = (cx - side / 2).round();
//     var y0 = (cy - side / 2).round();
//     var w = side.round();
//     if (x0 < 0) {
//       w += x0;
//       x0 = 0;
//     }
//     if (y0 < 0) {
//       w += y0;
//       y0 = 0;
//     }
//     w = math.min(w, original.width - x0);
//     w = math.min(w, original.height - y0);
//     if (w < 32) return null;
//
//     final cropped = img.copyCrop(
//       original,
//       x: x0,
//       y: y0,
//       width: w,
//       height: w,
//     );
//     return img.copyResize(cropped, width: 160, height: 160);
//   }
//
//   static List<double> _runEmbedding(img.Image image) {
//     final interpreter = _interpreter!;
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
//     interpreter.run(input, output);
//     return List<double>.from(output[0] as List);
//   }
// }
