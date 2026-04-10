import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../constant/color_config.dart';
import '../utils/mlkit_camera_image.dart';

enum _BlinkPhase { needOpen, needClosed, needOpenAgain }

/// Front camera → liveness (blink via ML Kit eye probabilities) → still capture with one face.
class FaceCaptureScreen extends StatefulWidget {
  const FaceCaptureScreen({super.key});

  @override
  State<FaceCaptureScreen> createState() => _FaceCaptureScreenState();
}

class _FaceCaptureScreenState extends State<FaceCaptureScreen> {
  List<CameraDescription> _allCameras = [];
  int _selectedIndex = 0;
  CameraController? _camera;
  FaceDetector? _faceDetector;
  bool _busy = false;
  bool _switchingCamera = false;
  String? _error;

  bool _liveStreamRunning = false;
  bool _blinkVerified = false;
  _BlinkPhase _blinkPhase = _BlinkPhase.needOpen;
  int _streamFrameTick = 0;
  bool _processingStreamFrame = false;

  static const double _eyeOpenMin = 0.55;
  static const double _eyeClosedMax = 0.38;

  @override
  void initState() {
    super.initState();
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
        enableLandmarks: false,
        enableContours: false,
        enableClassification: true,
        enableTracking: false,
      ),
    );
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _error = 'No camera found on this device.');
        return;
      }

      _allCameras = cameras;
      int start = 0;
      for (var i = 0; i < cameras.length; i++) {
        if (cameras[i].lensDirection == CameraLensDirection.front) {
          start = i;
          break;
        }
      }
      await _openCameraAt(start);
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _openCameraAt(int index) async {
    if (_allCameras.isEmpty || index < 0 || index >= _allCameras.length) return;

    setState(() => _switchingCamera = true);
    await _stopLivenessStreamOnly();
    await _camera?.dispose();
    _camera = null;
    _blinkVerified = false;
    _blinkPhase = _BlinkPhase.needOpen;
    if (mounted) setState(() {});

    try {
      final cam = _allCameras[index];
      final controller = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _selectedIndex = index;
        _switchingCamera = false;
      });

      _liveStreamRunning = true;
      try {
        await controller.startImageStream(_onCameraImage);
      } catch (e) {
        _liveStreamRunning = false;
        if (mounted) {
          setState(() {
            _error =
                'Could not start camera preview stream ($e). Try again or restart the app.';
          });
        }
        return;
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        setState(() {
          _switchingCamera = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _stopLivenessStreamOnly() async {
    if (!_liveStreamRunning) return;
    _liveStreamRunning = false;
    final c = _camera;
    if (c != null && c.value.isInitialized) {
      try {
        await c.stopImageStream();
      } catch (_) {}
    }
  }

  void _onCameraImage(CameraImage image) {
    if (!_liveStreamRunning ||
        _blinkVerified ||
        _processingStreamFrame ||
        _busy ||
        _switchingCamera) {
      return;
    }
    final cam = _camera;
    if (cam == null || !cam.value.isInitialized) return;

    _streamFrameTick++;
    if (_streamFrameTick % 5 != 0) return;

    final input = inputImageFromCameraImage(
      image: image,
      controller: cam,
      camera: cam.description,
    );
    if (input == null) return;

    _processingStreamFrame = true;
    final detector = _faceDetector;
    if (detector == null) {
      _processingStreamFrame = false;
      return;
    }

    detector.processImage(input).then((faces) {
      if (!mounted || !_liveStreamRunning || _blinkVerified) {
        _processingStreamFrame = false;
        return;
      }
      if (faces.length != 1) {
        _processingStreamFrame = false;
        return;
      }
      _advanceBlinkState(faces.first);
      _processingStreamFrame = false;
    }).catchError((_) {
      _processingStreamFrame = false;
    });
  }

  void _advanceBlinkState(Face face) {
    final l = face.leftEyeOpenProbability;
    final r = face.rightEyeOpenProbability;
    if (l == null || r == null) return;

    switch (_blinkPhase) {
      case _BlinkPhase.needOpen:
        if (l > _eyeOpenMin && r > _eyeOpenMin) {
          setState(() => _blinkPhase = _BlinkPhase.needClosed);
        }
        break;
      case _BlinkPhase.needClosed:
        if (l < _eyeClosedMax && r < _eyeClosedMax) {
          setState(() => _blinkPhase = _BlinkPhase.needOpenAgain);
        }
        break;
      case _BlinkPhase.needOpenAgain:
        if (l > _eyeOpenMin && r > _eyeOpenMin) {
          setState(() {
            _blinkVerified = true;
            _blinkPhase = _BlinkPhase.needOpen;
          });
          _stopLivenessStreamOnly();
        }
        break;
    }
  }

  Future<void> _flipCamera() async {
    if (_allCameras.length < 2 || _busy || _switchingCamera) return;
    final next = (_selectedIndex + 1) % _allCameras.length;
    await _openCameraAt(next);
  }

  @override
  void dispose() {
    _liveStreamRunning = false;
    _camera?.dispose();
    _faceDetector?.close();
    super.dispose();
  }

  String get _livenessHint {
    if (_blinkVerified) {
      return 'Liveness OK. Tap Capture face for attendance.';
    }
    switch (_blinkPhase) {
      case _BlinkPhase.needOpen:
        return 'Please blink your eyes: start with eyes clearly open.';
      case _BlinkPhase.needClosed:
        return 'Now close both eyes briefly (blink).';
      case _BlinkPhase.needOpenAgain:
        return 'Open your eyes again.';
    }
  }

  Future<void> _captureAndVerify() async {
    final cam = _camera;
    final detector = _faceDetector;
    if (cam == null ||
        !cam.value.isInitialized ||
        detector == null ||
        _busy ||
        _switchingCamera) {
      return;
    }
    if (!_blinkVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete the blink steps first.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final image = await cam.takePicture();
      final input = InputImage.fromFilePath(image.path);
      final faces = await detector.processImage(input);
      if (!mounted) return;
      if (faces.isEmpty) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No face detected. Center your face and try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (faces.length > 1) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Only one face should be visible.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      final f = faces.first;
      final l = f.leftEyeOpenProbability;
      final r = f.rightEyeOpenProbability;
      if (l != null && r != null && (l < 0.4 || r < 0.4)) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Keep your eyes open for the photo.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      if (mounted) {
        Navigator.of(context).pop<XFile>(image);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not capture: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canFlip = _allCameras.length > 1;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: ColorsConfig.appColor,
        title: const Text('Face attendance'),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (canFlip)
            IconButton(
              tooltip: 'Flip camera',
              onPressed: _flipCamera,
              icon: const Icon(Icons.flip_camera_ios_outlined),
            ),
        ],
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            )
          : _camera == null || !_camera!.value.isInitialized || _switchingCamera
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: AspectRatio(
                            aspectRatio: _camera!.value.aspectRatio,
                            child: CameraPreview(_camera!),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                      child: Column(
                        children: [
                          Text(
                            _livenessHint,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            canFlip
                                ? 'Front camera recommended. Flip only if needed.'
                                : 'Position your face in the frame.',
                            style: const TextStyle(color: Colors.white70),
                            textAlign: TextAlign.center,
                          ),
                          if (canFlip) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _busy ? null : _flipCamera,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white54),
                              ),
                              icon: const Icon(Icons.flip_camera_ios_outlined),
                              label: const Text('Flip camera'),
                            ),
                          ],
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton.icon(
                              onPressed: (_busy ||
                                      _switchingCamera ||
                                      !_blinkVerified)
                                  ? null
                                  : _captureAndVerify,
                              style: FilledButton.styleFrom(
                                backgroundColor: ColorsConfig.blueBorderColor,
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
                                    ? 'Checking…'
                                    : (!_blinkVerified
                                        ? 'Complete blink first'
                                        : 'Capture face'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
