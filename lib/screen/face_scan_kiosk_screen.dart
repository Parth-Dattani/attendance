import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/config/face_api.dart';
import 'package:connect_now/screen/register_face_screen.dart';
import 'package:connect_now/controller/attendance_controller.dart';
import 'package:connect_now/service/cloudinary_upload_service.dart';
import 'package:connect_now/service/face_match_service.dart';
import 'package:connect_now/service/laravel_client_api_service.dart';
import 'package:connect_now/utils/user_role_utils.dart';
import 'package:connect_now/utils/app_session.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

String _kioskMarkSuccessLine(Map<String, dynamic> apiResult) {
  final msg = apiResult['message']?.toString().trim();
  final emp = apiResult['employee'];
  if (emp is Map) {
    final m = Map<String, dynamic>.from(emp);
    final name = m['name']?.toString().trim() ?? '';
    final code = m['employee_code']?.toString().trim() ?? '';
    if (name.isNotEmpty) {
      final who = code.isNotEmpty ? '$name ($code)' : name;
      if (msg != null && msg.isNotEmpty) return '$msg — $who';
      return 'Marked: $who';
    }
  }
  return msg ?? 'Attendance marked';
}

/// Auto face scan: camera runs periodically; matches server registrations via
/// [LaravelClientApiService.markAttendanceWithFace], then optional Firestore fallback.
class FaceScanKioskScreen extends StatefulWidget {
  const FaceScanKioskScreen({super.key, this.exitAfterSuccess = true});

  /// When true, returns to the previous route a few seconds after a successful mark.
  final bool exitAfterSuccess;

  @override
  State<FaceScanKioskScreen> createState() => _FaceScanKioskScreenState();
}

class _FaceScanKioskScreenState extends State<FaceScanKioskScreen> {
  final AttendanceController _office = Get.find<AttendanceController>();

  CameraController? _camera;
  List<CameraDescription> _allCameras = [];
  int _cameraIndex = 0;

  List<
      ({
        String uid,
        String name,
        String displayId,
        List<double> embedding,
        int? laravelEmployeeId,
      })> _candidates = [];

  Timer? _scanTimer;
  bool _busy = false;
  bool _initCam = true;
  String? _error;
  String? _hint;

  bool _showSuccess = false;
  String _successName = '';
  String _successGreeting = '';
  String _successTime = '';
  String _successId = '';
  String _successActionLine = '';

  String? _lastMatchedUid;
  DateTime _lastMatchCooldown = DateTime.fromMillisecondsSinceEpoch(0);

  /// Reuse GPS for a short window — [getCurrentPosition] is often the slowest step.
  static const Duration _positionCacheTtl = Duration(seconds: 90);
  Position? _cachedPosition;
  DateTime? _cachedPositionAt;

  /// Slightly faster retries when no face yet; heavy work is in [_scanOnce].
  static const int _kioskScanIntervalMs = 2000;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    if (!AppSession.isLoggedIn) {
      setState(() => _error = 'Not signed in.');
      return;
    }
    Map<String, dynamic>? data;
    String effectiveRole;
    if (LaravelClientApiService.hasBearerToken) {
      final ar = AppSession.cachedApiRole?.trim();
      effectiveRole =
          (ar != null && ar.isNotEmpty) ? ar : 'user';
    } else {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(AppSession.userId!)
          .get();
      data = userDoc.data();
      final role = data?['role']?.toString().trim();
      effectiveRole = (role != null && role.isNotEmpty)
          ? role
          : (AppSession.cachedApiRole ?? 'user');
    }
    if (!isAdminLikeRole(effectiveRole)) {
      setState(() => _error = 'Only an admin can use smart face scan.');
      return;
    }

    final companyId = data?['companyId']?.toString().trim();
    if (companyId != null && companyId.isNotEmpty) {
      await _loadCandidates(companyId);
    } else {
      if (mounted) setState(() => _candidates = []);
    }

    if (_candidates.isEmpty && !LaravelClientApiService.hasBearerToken) {
      setState(() => _error =
          'No API session or saved face embeddings. Sign in with your Laravel account, or register faces in ☰ → Register employee face (Firestore).');
      return;
    }

    await _ensureLocation();
    if (!mounted) return;
    if (_error != null) return;
    await _openCamera();
    if (!mounted) return;
    setState(() {
      _initCam = false;
      _hint =
          'Hold still — attendance submits automatically when your face matches a registration.';
    });
    unawaited(_warmLocationCache());
    _scanTimer = Timer.periodic(
      const Duration(milliseconds: _kioskScanIntervalMs),
      (_) => unawaited(_scanOnce()),
    );
  }

  Future<void> _warmLocationCache() async {
    try {
      await _locationForAttendance();
    } catch (_) {}
  }

  Future<Position> _locationForAttendance() async {
    final now = DateTime.now();
    final c = _cachedPosition;
    final at = _cachedPositionAt;
    if (c != null &&
        at != null &&
        now.difference(at) < _positionCacheTtl) {
      return c;
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
      ),
    );
    _cachedPosition = pos;
    _cachedPositionAt = now;
    return pos;
  }

  /// Cloudinary is slow; record attendance first, then patch URL in the background.
  void _deferKioskFaceUpload({
    required String imagePath,
    required DocumentReference docRef,
    required bool isCheckout,
  }) {
    unawaited(() async {
      final f = File(imagePath);
      try {
        if (!await f.exists()) return;
        final url = await uploadImageToCloudinary(f);
        if (isCheckout) {
          await docRef.update({'checkOutFaceImageUrl': url});
        } else {
          await docRef.update({'faceImageUrl': url});
        }
      } catch (_) {}
      await _safeDelete(f);
    }());
  }

  Future<void> _loadCandidates(String companyId) async {
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .where('companyId', isEqualTo: companyId)
        .get();

    final list = <
        ({
          String uid,
          String name,
          String displayId,
          List<double> embedding,
          int? laravelEmployeeId,
        })>[];
    for (final d in snap.docs) {
      final m = d.data();
      if (m['role']?.toString() != 'user') continue;
      final raw = m['faceEmbedding'];
      if (raw is! List || raw.length != 128) continue;
      final emb = raw.map((e) => (e as num).toDouble()).toList();
      final name = m['name']?.toString().trim() ?? 'Employee';
      final code = m['employeeCode']?.toString().trim();
      final displayId = (code != null && code.isNotEmpty)
          ? code
          : d.id.length > 6
              ? d.id.substring(d.id.length - 6)
              : d.id;
      int? laravelEid;
      final leRaw =
          m['laravelEmployeeId'] ?? m['employee_id'] ?? m['employeeId'];
      if (leRaw is int) {
        laravelEid = leRaw;
      } else if (leRaw != null) {
        laravelEid = int.tryParse(leRaw.toString());
      }
      list.add((
        uid: d.id,
        name: name,
        displayId: displayId,
        embedding: emb,
        laravelEmployeeId: laravelEid,
      ));
    }
    if (mounted) {
      setState(() => _candidates = list);
    }
  }

  /// After the API marks attendance for whoever matched, map that person to their
  /// Firestore `users` doc id so cooldown (and any Firestore fallback) tracks **per employee**,
  /// not the Laravel numeric `employee.id` alone.
  String _firestoreUidForApiMatchedEmployee({
    required int? apiLaravelEmployeeId,
    required List<double> capturedEmbedding,
  }) {
    if (apiLaravelEmployeeId != null) {
      for (final c in _candidates) {
        if (c.laravelEmployeeId == apiLaravelEmployeeId) return c.uid;
      }
    }
    final local = FaceMatchService.bestEmployeeMatch(
      capturedNormalized128: capturedEmbedding,
      candidates: _candidates
          .map(
            (e) => (
              uid: e.uid,
              name: e.name,
              embedding: e.embedding,
            ),
          )
          .toList(),
    );
    if (local != null) return local.uid;
    if (apiLaravelEmployeeId != null) return 'laravel:$apiLaravelEmployeeId';
    return 'unknown';
  }

  Future<void> _ensureLocation() async {
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    if (p == LocationPermission.deniedForever ||
        p == LocationPermission.denied) {
      if (!mounted) return;
      if (LaravelClientApiService.hasBearerToken) {
        setState(() {
          _hint =
              'Location off — server face check still works. Enable location for office-radius check on device-only match.';
        });
      } else {
        setState(() =>
            _error = 'Location permission is required for attendance.');
      }
    }
  }

  void _scheduleSuccessExit() {
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (!mounted) return;
      setState(() => _showSuccess = false);
      if (widget.exitAfterSuccess) {
        Get.back<void>();
      }
    });
  }

  Future<void> _openCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _error = 'No camera on this device.');
        return;
      }
      _allCameras = cameras;
      var idx = 0;
      for (var i = 0; i < cameras.length; i++) {
        if (cameras[i].lensDirection == CameraLensDirection.front) {
          idx = i;
          break;
        }
      }
      _cameraIndex = idx;
      final c = CameraController(
        cameras[idx],
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup:
            Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
      );
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _camera = c);
    } catch (e) {
      setState(() => _error = 'Camera error: $e');
    }
  }

  Future<void> _flipCamera() async {
    if (_allCameras.length < 2 || _busy || _camera == null) return;
    _scanTimer?.cancel();
    await _camera!.dispose();
    setState(() {
      _camera = null;
      _cameraIndex = (_cameraIndex + 1) % _allCameras.length;
    });
    try {
      final c = CameraController(
        _allCameras[_cameraIndex],
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _camera = c);
      _scanTimer = Timer.periodic(
        const Duration(milliseconds: _kioskScanIntervalMs),
        (_) => unawaited(_scanOnce()),
      );
    } catch (e) {
      setState(() => _error = 'Camera: $e');
    }
  }

  /// Today's attendance row with clock-in but no clock-out yet, if any.
  Future<({String docId, DateTime clockIn})?> _openAttendanceToday(
      String uid) async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final qs = await FirebaseFirestore.instance
        .collection('attendance')
        .where('uid', isEqualTo: uid)
        .limit(24)
        .get();
    for (final d in qs.docs) {
      final m = d.data();
      final ci = m['clockInTime']?.toString() ?? '';
      if (!ci.contains(today)) continue;
      if (m['clockOutTime'] != null) continue;
      final clockIn = DateTime.tryParse(ci);
      if (clockIn == null) continue;
      return (docId: d.id, clockIn: clockIn);
    }
    return null;
  }

  Future<void> _scanOnce() async {
    if (_busy ||
        _showSuccess ||
        _camera == null ||
        !_camera!.value.isInitialized ||
        _error != null) {
      return;
    }

    final now = DateTime.now();
    if (_lastMatchedUid != null &&
        now.difference(_lastMatchCooldown) < const Duration(seconds: 5)) {
      return;
    }

    setState(() => _busy = true);
    XFile? shot;
    try {
      shot = await _camera!.takePicture();
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      return;
    }

    try {
      final file = File(shot.path);
      final emb = await FaceMatchService.embeddingFromFileSafe(file);
      if (emb == null || !mounted) {
        await _safeDelete(file);
        if (mounted) setState(() => _busy = false);
        return;
      }

      try {
        final apiResult = await LaravelClientApiService.markAttendanceWithFace(
          embedding: emb,
        );
        if (apiResult['success'] == true && mounted) {
          final emp = apiResult['employee'];
          var empName = 'Employee';
          var empCode = '';
          int? apiEmployeeId;
          if (emp is Map) {
            empName = emp['name']?.toString() ?? empName;
            empCode = emp['employee_code']?.toString() ?? '';
            final idRaw = emp['id'];
            if (idRaw is int) {
              apiEmployeeId = idRaw;
            } else {
              apiEmployeeId = int.tryParse(idRaw?.toString() ?? '');
            }
          }
          final cooldownKey = _firestoreUidForApiMatchedEmployee(
            apiLaravelEmployeeId: apiEmployeeId,
            capturedEmbedding: emb,
          );
          await _safeDelete(file);
          final nowClock = DateTime.now();
          final h = nowClock.hour;
          final greet = h < 12
              ? 'Good morning'
              : h < 17
                  ? 'Good afternoon'
                  : 'Good evening';
          if (!mounted) return;
          setState(() {
            _busy = false;
            _showSuccess = true;
            _successName = empName;
            _successGreeting = greet;
            _successTime = DateFormat.jm().format(nowClock);
            _successId = empCode.isNotEmpty
                ? empCode
                : (emp is Map ? '${emp['id'] ?? ''}' : '');
            _successActionLine = _kioskMarkSuccessLine(apiResult);
            _lastMatchedUid = cooldownKey;
            _lastMatchCooldown = DateTime.now();
          });
          _scheduleSuccessExit();
          return;
        }
      } on LaravelUnauthorizedException {
        await _safeDelete(file);
        if (mounted) setState(() => _busy = false);
        return;
      } on LaravelClientApiException catch (e) {
        final msg = e.message.toLowerCase();
        final noMatch =
            msg.contains('no matching') || msg.contains('face found');
        if (e.clientIssue == kFlutterClientIssueNativeMlCannotMatchWeb) {
          await _safeDelete(file);
          if (mounted) {
            setState(() => _busy = false);
            Get.toNamed(RegisterFaceScreen.pageId);
          }
          return;
        }
        if (!noMatch) {
          await _safeDelete(file);
          if (mounted) {
            setState(() {
              _busy = false;
              _hint = e.message;
            });
          }
          return;
        }
      } catch (_) {}

      final match = FaceMatchService.bestEmployeeMatch(
        capturedNormalized128: emb,
        candidates: _candidates
            .map(
              (e) => (
                uid: e.uid,
                name: e.name,
                embedding: e.embedding,
              ),
            )
            .toList(),
      );

      if (match == null || !mounted) {
        await _safeDelete(file);
        if (mounted) setState(() => _busy = false);
        return;
      }

      ({
        String uid,
        String name,
        String displayId,
        List<double> embedding,
        int? laravelEmployeeId,
      })? cand;
      for (final c in _candidates) {
        if (c.uid == match.uid) {
          cand = c;
          break;
        }
      }
      if (cand == null) {
        await _safeDelete(file);
        if (mounted) setState(() => _busy = false);
        return;
      }
      final picked = cand;
      final openFuture = _openAttendanceToday(match.uid);
      final posFuture = _locationForAttendance();
      final openToday = await openFuture;
      final pos = await posFuture;
      final dist = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        _office.officeLat.value,
        _office.officeLng.value,
      );
      final inOffice = dist <= _office.officeRadius.value;
      if (!inOffice && _office.officeLat.value != 0) {
        await _safeDelete(file);
        if (mounted) {
          setState(() {
            _busy = false;
            _hint = 'Outside office radius — move closer to the office.';
          });
        }
        return;
      }

      final adminUid = AppSession.userId!;
      final now = DateTime.now();

      if (openToday != null) {
        Duration diff = now.difference(openToday.clockIn);
        if (diff.isNegative) diff = Duration.zero;
        final totalMinutes = diff.inMinutes;
        final formattedTotalHours =
            '${(totalMinutes ~/ 60).toString().padLeft(2, '0')}:${(totalMinutes % 60).toString().padLeft(2, '0')}';

        final update = <String, dynamic>{
          'clockOutTime': now.toIso8601String(),
          'totalHours': formattedTotalHours,
          'checkOutLat': pos.latitude,
          'checkOutLong': pos.longitude,
          'captureModeCheckout': 'image',
          'faceCheckOutVerified': true,
          'kioskAutoFaceCheckout': true,
          'markedOutByUid': adminUid,
        };

        final checkoutRef = FirebaseFirestore.instance
            .collection('attendance')
            .doc(openToday.docId);
        await checkoutRef.update(update);

        _deferKioskFaceUpload(
          imagePath: shot.path,
          docRef: checkoutRef,
          isCheckout: true,
        );
        if (!mounted) return;

        final h = now.hour;
        final greet = h < 12
            ? 'Good morning'
            : h < 17
                ? 'Good afternoon'
                : 'Good evening';

        setState(() {
          _busy = false;
          _showSuccess = true;
          _successName = match.name;
          _successGreeting = greet;
          _successTime = DateFormat.jm().format(now);
          _successId = picked.displayId;
          _successActionLine = 'Checked out at $_successTime';
          _lastMatchedUid = match.uid;
          _lastMatchCooldown = DateTime.now();
        });
      } else {
        final clockIn = now;
        final data = <String, dynamic>{
          'uid': match.uid,
          'name': match.name,
          'clockInTime': clockIn.toIso8601String(),
          'clockOutTime': null,
          'locationVerified': inOffice,
          'latitude': pos.latitude,
          'longitude': pos.longitude,
          'totalHours': '00:00',
          'timestamp': FieldValue.serverTimestamp(),
          'captureMode': 'image',
          'faceAttendanceVerified': true,
          'kioskAutoFace': true,
          'markedByUid': adminUid,
        };

        final checkInRef =
            await FirebaseFirestore.instance.collection('attendance').add(data);

        _deferKioskFaceUpload(
          imagePath: shot.path,
          docRef: checkInRef,
          isCheckout: false,
        );

        if (!mounted) return;

        final h = clockIn.hour;
        final greet = h < 12
            ? 'Good morning'
            : h < 17
                ? 'Good afternoon'
                : 'Good evening';

        setState(() {
          _busy = false;
          _showSuccess = true;
          _successName = match.name;
          _successGreeting = greet;
          _successTime = DateFormat.jm().format(clockIn);
          _successId = picked.displayId;
          _successActionLine = 'Marked attendance at $_successTime';
          _lastMatchedUid = match.uid;
          _lastMatchCooldown = DateTime.now();
        });
      }

      _scheduleSuccessExit();
    } catch (e) {
      await _safeDelete(File(shot.path));
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _safeDelete(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  PreferredSizeWidget _kioskAppBar() {
    return AppBar(
      backgroundColor: ColorsConfig.appColor,
      title: const Text('Attendance'),
      foregroundColor: Colors.white,
      elevation: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;

    if (_error != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: _kioskAppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ),
        ),
      );
    }

    if (_initCam || _camera == null || !_camera!.value.isInitialized) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: _kioskAppBar(),
        body: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    final preview = Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: Colors.black,
          child: Center(
            child: AspectRatio(
              aspectRatio: _camera!.value.aspectRatio,
              child: CameraPreview(_camera!),
            ),
          ),
        ),
        if (_busy)
          Container(
            color: Colors.green.withValues(alpha: 0.12),
          ),
        Center(
          child: Container(
            width: 260,
            height: 320,
            decoration: BoxDecoration(
              border: Border.all(
                color: _busy ? Colors.greenAccent : Colors.white70,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        Positioned(
          top: 24,
          left: 16,
          right: 16,
          child: Text(
            'FACE RECOGNITION APP',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              shadows: [
                Shadow(
                  color: Colors.black.withValues(alpha: 0.85),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final footerText = _hint ??
        'Hold still — we match your face to registered employees and submit attendance.';

    final bottomBar = Material(
      elevation: 12,
      color: const Color(0xFFFFC107),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  footerText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF1A237E),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_allCameras.length > 1)
                IconButton(
                  tooltip: 'Flip camera',
                  onPressed: _busy ? null : _flipCamera,
                  icon: const Icon(Icons.cameraswitch, color: Color(0xFF1A237E)),
                ),
            ],
          ),
        ),
      ),
    );

    final successCard = AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      child: !_showSuccess
          ? const SizedBox.shrink()
          : Material(
              key: const ValueKey('ok'),
              elevation: 12,
              borderRadius: BorderRadius.circular(20),
              color: const Color(0xFFE8F5E9),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: wide
                    ? Row(
                        children: [
                          _successLeading(),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _successTextColumn(
                              align: CrossAxisAlignment.start,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _successLeading(),
                          const SizedBox(height: 16),
                          _successTextColumn(
                            align: CrossAxisAlignment.center,
                          ),
                        ],
                      ),
              ),
            ),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _kioskAppBar(),
      body: SafeArea(
        top: false,
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 5, child: preview),
                  Expanded(
                    flex: 4,
                    child: Container(
                      color: const Color(0xFF0d0d0d),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Center(child: successCard),
                          ),
                          bottomBar,
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  Expanded(child: preview),
                  if (_showSuccess)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: successCard,
                    ),
                  bottomBar,
                ],
              ),
      ),
    );
  }

  Widget _successLeading() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 56),
        const SizedBox(height: 8),
        CircleAvatar(
          radius: 36,
          backgroundColor: ColorsConfig.appColor,
          child: Text(
            _successName.isNotEmpty ? _successName[0].toUpperCase() : '?',
            style: const TextStyle(
              fontSize: 28,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _successTextColumn({required CrossAxisAlignment align}) {
    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _successGreeting,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _successName,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1B5E20),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'ID: $_successId',
          style: TextStyle(fontSize: 16, color: Colors.grey[700]),
        ),
        const SizedBox(height: 12),
        Text(
          _successActionLine.isNotEmpty
              ? _successActionLine
              : 'Marked attendance at $_successTime',
          style: TextStyle(fontSize: 15, color: Colors.grey[800]),
        ),
      ],
    );
  }
}
