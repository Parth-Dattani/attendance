import 'dart:io';

import 'package:camera/camera.dart';
import 'package:connect_now/config/face_api.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/service/face_match_service.dart';
import 'package:connect_now/service/laravel_client_api_service.dart';
import 'package:connect_now/utils/app_session.dart';
import 'package:flutter/material.dart';
import 'face_capture_screen.dart';

/// Self-service: `POST /client/employee-faces` with ML Kit / FaceNet (omit `embedding_model`).
class RegisterFaceScreen extends StatefulWidget {
  const RegisterFaceScreen({super.key});

  static const pageId = '/RegisterFaceScreen';

  @override
  State<RegisterFaceScreen> createState() => _RegisterFaceScreenState();
}

class _RegisterFaceScreenState extends State<RegisterFaceScreen> {
  bool _busy = false;

  Future<void> _captureAndRegister() async {
    final eid = AppSession.resolvedEmployeeIdForFaceApi;
    if (eid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not resolve a numeric employee id for this login. '
            'Ensure the API returns user.id / employee_id, or ask an admin to register your face.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final XFile? image = await Navigator.of(context).push<XFile>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const FaceCaptureScreen(),
      ),
    );
    if (image == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final embedding =
          await FaceMatchService.embeddingFromFile(File(image.path));
      await LaravelClientApiService.registerEmployeeFace(
        employeeId: eid,
        embedding: embedding,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Face registered on this phone ($kEmbeddingModelMobile / server default).',
          ),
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
    final eid = AppSession.resolvedEmployeeIdForFaceApi;
    final uid = AppSession.userId ?? '—';
    final storedEmp = AppSession.laravelEmployeeId;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register face on this phone'),
        backgroundColor: ColorsConfig.appColor,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Logged-in user id: $uid',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey[900],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              storedEmp != null
                  ? 'API employee_id: $storedEmp (used for registration).'
                  : (eid != null
                      ? 'Using numeric user id as employee_id: $eid.'
                      : 'No numeric employee id resolved.'),
              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
            ),
            const SizedBox(height: 12),
            Text(
              eid == null
                  ? 'Sign in again after the API returns employee_id or a numeric user id.'
                  : 'Uses the same ML Kit + FaceNet pipeline as attendance. '
                      'Web-only face registration is not enough for check-in from this app.',
              style: TextStyle(fontSize: 14, color: Colors.grey[800]),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy || eid == null ? null : _captureAndRegister,
              icon: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.camera_alt_outlined),
              label: Text(_busy ? 'Saving…' : 'Capture & register face'),
              style: FilledButton.styleFrom(
                backgroundColor: ColorsConfig.appColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
