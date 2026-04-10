import 'dart:io';

import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../constant/color_config.dart';
import '../service/cloudinary_upload_service.dart';
import '../service/face_match_service.dart';
import 'face_capture_screen.dart';

/// One-time (or update) face photo for the signed-in user; stored in Firestore + Cloudinary.
class RegisterFaceScreen extends StatefulWidget {
  static const pageId = '/RegisterFaceScreen';

  const RegisterFaceScreen({super.key});

  @override
  State<RegisterFaceScreen> createState() => _RegisterFaceScreenState();
}

class _RegisterFaceScreenState extends State<RegisterFaceScreen> {
  bool _busy = false;
  String? _registeredUrl;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (!mounted) return;
    final url = doc.data()?['registeredFaceUrl'] as String?;
    setState(() => _registeredUrl = url);
  }

  Future<void> _captureAndSave() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final XFile? image = await Navigator.of(context).push<XFile>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const FaceCaptureScreen(),
      ),
    );
    if (image == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final url = await uploadImageToCloudinary(File(image.path));
      final embedding =
          await FaceMatchService.embeddingFromFile(File(image.path));
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'registeredFaceUrl': url,
        'faceEmbedding': embedding,
        'faceRegisteredAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      setState(() {
        _registeredUrl = url;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Face registered successfully.'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register face'),
        backgroundColor: ColorsConfig.appColor,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Take a clear selfie once. You will be asked to blink for liveness, '
              'then we save your photo and a secure face profile (embedding) for attendance checks. '
              'You can update anytime.',
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
            const SizedBox(height: 20),
            if (_registeredUrl != null) ...[
              const Text(
                'Current photo',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Image.network(
                    _registeredUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: Colors.grey.shade200,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            FilledButton.icon(
              onPressed: _busy ? null : _captureAndSave,
              style: FilledButton.styleFrom(
                backgroundColor: ColorsConfig.blueBorderColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.camera_alt),
              label: Text(
                _busy
                    ? 'Saving…'
                    : (_registeredUrl == null
                        ? 'Capture & register face'
                        : 'Update face photo'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
