import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../constant/color_config.dart';
import '../config/face_api.dart';
import 'register_face_screen.dart';
import '../constant/text_style.dart';
import '../controller/attendance_controller.dart';
import '../utils/app_session.dart';
import '../utils/user_role_utils.dart';
import '../service/cloudinary_upload_service.dart';
import '../service/face_match_service.dart';
import '../service/laravel_client_api_service.dart';
import 'face_capture_screen.dart';

int? _laravelEmployeeIdFromMap(Map<String, dynamic> m) {
  final v = m['id'] ?? m['employee_id'];
  if (v is int) return v;
  return int.tryParse(v?.toString() ?? '');
}

String _displayEmployeeName(Map<String, dynamic> m) {
  final n = m['name']?.toString().trim();
  if (n != null && n.isNotEmpty) return n;
  final id = _laravelEmployeeIdFromMap(m);
  return id != null ? 'Employee #$id' : 'Employee';
}

bool _employeeHasMobileRegistration(List<dynamic> regs, int employeeId) {
  for (final r in regs) {
    if (r is! Map) continue;
    final row = Map<String, dynamic>.from(r);
    final eid = (row['employee_id'] as num?)?.toInt();
    if (eid != employeeId) continue;
    final model = row['embedding_model']?.toString().trim();
    if (model == null ||
        model.isEmpty ||
        model == kEmbeddingModelMobile) {
      return true;
    }
  }
  return false;
}

/// True only if this employee can be matched with the **mobile** pipeline on the server.
///
/// `employees[].has_face` can be true when only a **web** (face-api.js) embedding exists.
/// In that case mark-with-face still fails — so when `registrations` include this employee,
/// we require at least one mobile-compatible row ([kEmbeddingModelMobile] or empty model).
bool _serverEmployeeReadyForMark(Map<String, dynamic> facesPayload, int employeeId) {
  final regs = (facesPayload['registrations'] as List?) ?? [];

  var anyRegForEmployee = false;
  for (final r in regs) {
    if (r is! Map) continue;
    final m = Map<String, dynamic>.from(r);
    if ((m['employee_id'] as num?)?.toInt() == employeeId) {
      anyRegForEmployee = true;
      break;
    }
  }
  if (anyRegForEmployee) {
    return _employeeHasMobileRegistration(regs, employeeId);
  }

  final emps = facesPayload['employees'] as List?;
  if (emps != null) {
    for (final raw in emps) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      final id = (m['id'] as num?)?.toInt();
      if (id != employeeId) continue;
      if (m['has_face'] == true) return true;
      if (m['has_face'] == false) return false;
    }
  }
  if (regs.isEmpty && emps == null) return true;
  return false;
}

/// When API returns raw `embedding` on registration rows, compare before calling mark.
double? _minLiveToStoredRegistrationDistance(
  Map<String, dynamic> facesPayload,
  int employeeId,
  List<double> live,
) {
  final regs = (facesPayload['registrations'] as List?) ?? [];
  var best = double.infinity;
  for (final r in regs) {
    if (r is! Map) continue;
    final m = Map<String, dynamic>.from(r);
    if ((m['employee_id'] as num?)?.toInt() != employeeId) continue;
    final raw = m['embedding'];
    if (raw is! List || raw.length != 128) continue;
    final reg = raw.map((e) => (e as num).toDouble()).toList();
    final d = FaceMatchService.l2DistanceBetweenNormalized128(live, reg);
    if (d < best) best = d;
  }
  if (best == double.infinity) return null;
  return best;
}

String _friendlyMarkFaceError(String msg) {
  final lower = msg.toLowerCase();
  final looksLikeNoMobileMatch = lower.contains('no matching') ||
      lower.contains('embedding_model') ||
      lower.contains('128-d');
  if (!looksLikeNoMobileMatch) return msg;
  return '$msg\n\n'
      'If you already used this app: the server may only have an older **web** face on file. '
      'Use ☰ Register employee face again for this person (mobile), or confirm the correct '
      'employee is selected.';
}

class AttendanceDetailScreen extends StatefulWidget {
  final String? recordId;
  /// When set, attendance is recorded for this user (admin kiosk pick); otherwise current user.
  final String? kioskEmployeeUid;
  /// When opening from the attendance roster, pre-select this Laravel `employee_id`.
  final int? preselectedLaravelEmployeeId;

  const AttendanceDetailScreen({
    super.key,
    this.recordId,
    this.kioskEmployeeUid,
    this.preselectedLaravelEmployeeId,
  });

  @override
  State<AttendanceDetailScreen> createState() => _AttendanceDetailScreenState();
}

class _AttendanceDetailScreenState extends State<AttendanceDetailScreen> {
  final AttendanceController controller = Get.find<AttendanceController>();
  final TextEditingController nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  XFile? _faceImage;

  bool get _isEmployee => !isAdminLikeRole(controller.userRole.value);
  /// Employees must always capture face + match registered photo (no "Normal" bypass).
  bool get _requireFace => _isEmployee;

  /// New check-in with Laravel API uses mark-with-face for both employees and admins.
  bool get _apiAddAttendance =>
      LaravelClientApiService.hasBearerToken && widget.recordId == null;

  /// Face capture block: API add (everyone) or legacy add (employees only), or employee checkout.
  /// Must read [AttendanceController.userRole] when used inside [Obx] so GetX can subscribe.
  bool _faceCaptureVisible() {
    final role = controller.userRole.value;
    if (widget.recordId == null) {
      if (LaravelClientApiService.hasBearerToken) return true;
      return !isAdminLikeRole(role);
    }
    return !isAdminLikeRole(role);
  }

  List<Map<String, dynamic>> _apiEmployees = [];
  int? _selectedLaravelEmployeeId;
  bool _apiEmployeesLoading = false;
  String? _apiEmployeesError;

  @override
  void initState() {
    super.initState();
    controller.toggleTimeMode(true);

    if (widget.recordId == null) {
      if (LaravelClientApiService.hasBearerToken) {
        unawaited(_loadApiEmployeesForPicker());
      } else {
        _fetchUserName();
      }
    } else {
      _fetchExistingRecord();
    }
  }

  Future<void> _loadApiEmployeesForPicker() async {
    setState(() {
      _apiEmployeesLoading = true;
      _apiEmployeesError = null;
    });
    try {
      final list = await LaravelClientApiService.fetchEmployees();
      if (!mounted) return;
      final adminLike =
          isAdminLikeRole(AppSession.cachedApiRole ?? controller.userRole.value);
      var rows = list
          .map((e) => Map<String, dynamic>.from(e))
          .where((m) => _laravelEmployeeIdFromMap(m) != null)
          .toList();
      if (!adminLike) {
        final mine = AppSession.resolvedEmployeeIdForFaceApi;
        if (mine != null) {
          rows = rows.where((m) => _laravelEmployeeIdFromMap(m) == mine).toList();
        }
        if (rows.isEmpty) {
          final email = AppSession.userEmail?.trim().toLowerCase();
          if (email != null && email.isNotEmpty) {
            for (final m in list) {
              final mm = Map<String, dynamic>.from(m);
              if ((mm['email']?.toString().toLowerCase()) == email) {
                rows = [mm];
                break;
              }
            }
          }
        }
      }
      int? initialId;
      String initialName = '';
      if (adminLike && rows.isNotEmpty) {
        initialId = _laravelEmployeeIdFromMap(rows.first);
        initialName = _displayEmployeeName(rows.first);
      } else if (rows.length == 1) {
        initialId = _laravelEmployeeIdFromMap(rows.first);
        initialName = _displayEmployeeName(rows.first);
      } else if (!adminLike && rows.isNotEmpty) {
        initialId = _laravelEmployeeIdFromMap(rows.first);
        initialName = _displayEmployeeName(rows.first);
      } else if (!adminLike) {
        initialId = AppSession.resolvedEmployeeIdForFaceApi;
        initialName = AppSession.userName?.trim().isNotEmpty == true
            ? AppSession.userName!.trim()
            : (AppSession.userEmail ?? 'You');
      }
      final pre = widget.preselectedLaravelEmployeeId;
      if (pre != null) {
        for (final m in rows) {
          final id = _laravelEmployeeIdFromMap(m);
          if (id == pre) {
            initialId = id;
            initialName = _displayEmployeeName(m);
            break;
          }
        }
      }
      setState(() {
        _apiEmployees = rows;
        _selectedLaravelEmployeeId = initialId;
        _apiEmployeesLoading = false;
        if (initialName.isNotEmpty) nameController.text = initialName;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _apiEmployeesLoading = false;
          _apiEmployeesError = e.toString();
        });
      }
    }
  }

  Future<void> _fetchUserName() async {
    try {
      if (LaravelClientApiService.hasBearerToken) {
        return;
      }
      final uid = widget.kioskEmployeeUid ?? AppSession.userId!;
      DocumentSnapshot userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (userDoc.exists) {
        setState(() {
          nameController.text = userDoc.get('name') ?? "";
        });
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Future<void> _fetchExistingRecord() async {
    try {
      var doc = await FirebaseFirestore.instance
          .collection('attendance')
          .doc(widget.recordId)
          .get();
      if (doc.exists) {
        var data = doc.data()!;
        setState(() {
          nameController.text = data['name'] ?? "";
          if (data['clockInTime'] != null) {
            controller.selectedClockIn.value =
                DateTime.parse(data['clockInTime']);
          }
        });
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.recordId == null ? "Add Attendance" : "Edit Attendance",
          style: CustomTextStyle.appBarText,
        ),
        backgroundColor: ColorsConfig.appColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (_apiAddAttendance) ...[
                if (_apiEmployeesLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_apiEmployeesError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _apiEmployeesError!,
                      style: TextStyle(color: Colors.red[800], fontSize: 13),
                    ),
                  )
                else
                  Obx(() {
                    final admin = isAdminLikeRole(controller.userRole.value);
                    if (!admin) {
                      return TextFormField(
                        controller: nameController,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Employee',
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    }
                    return DropdownButtonFormField<int>(
                      value: _selectedLaravelEmployeeId,
                      decoration: InputDecoration(
                        labelText: 'Employee',
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      hint: const Text('Select employee'),
                      isExpanded: true,
                      items: _apiEmployees
                          .map((m) {
                            final id = _laravelEmployeeIdFromMap(m);
                            if (id == null) return null;
                            return DropdownMenuItem<int>(
                              value: id,
                              child: Text(
                                _displayEmployeeName(m),
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          })
                          .whereType<DropdownMenuItem<int>>()
                          .toList(),
                      onChanged: (v) {
                        setState(() {
                          _selectedLaravelEmployeeId = v;
                          if (v != null) {
                            for (final m in _apiEmployees) {
                              if (_laravelEmployeeIdFromMap(m) == v) {
                                nameController.text = _displayEmployeeName(m);
                                break;
                              }
                            }
                          }
                        });
                      },
                    );
                  }),
                if (!_apiEmployeesLoading &&
                    _apiEmployeesError == null &&
                    _apiEmployees.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'No employees returned for your account. Check API access or ask an admin.',
                      style: TextStyle(color: Colors.orange[900], fontSize: 13),
                    ),
                  ),
              ] else
                TextFormField(
                  controller: nameController,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: "Employee Name",
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Obx(() => SwitchListTile(
                    title: const Text("Auto System Time"),
                    value: controller.isAutoTime.value,
                    onChanged: isAdminLikeRole(controller.userRole.value)
                        ? (val) => controller.toggleTimeMode(val)
                        : null,
                  )),
              Obx(() {
                if (!_faceCaptureVisible()) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    const Text(
                      'Face verification',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.recordId == null
                          ? (_apiAddAttendance
                              ? "Choose the correct employee above, then capture that person's face. "
                                  "The server matches the same 128-D mobile profile used at registration."
                              : "You must capture your face; it must match your registered profile. Ask your admin to register your face if needed. Another person's face will not pass.")
                          : 'Check-out: same face match required as at check-in.',
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Face capture',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_faceImage != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_faceImage!.path),
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final result = await Navigator.of(context).push<XFile>(
                          MaterialPageRoute(
                            fullscreenDialog: true,
                            builder: (_) => const FaceCaptureScreen(),
                          ),
                        );
                        if (result != null) {
                          setState(() => _faceImage = result);
                        }
                      },
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(
                        _faceImage == null ? 'Capture face' : 'Retake photo',
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 40),
              Obx(() {
                bool loading = controller.isLoading.value;
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: loading
                        ? Colors.grey
                        : ColorsConfig.blueBorderColor,
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: loading ? null : () => _handleSave(),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          widget.recordId == null
                              ? "SAVE ATTENDANCE"
                              : "UPDATE ATTENDANCE",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    if (_apiAddAttendance) {
      if (_selectedLaravelEmployeeId == null) {
        _showErrorSnackBar(
          'Select an employee, or sign in again if your profile has no employee id.',
        );
        return;
      }
      if (_faceImage == null) {
        _showErrorSnackBar("Capture the employee's face before saving.");
        return;
      }
    } else if (_requireFace && _faceImage == null) {
      _showErrorSnackBar('Capture your face before saving.');
      return;
    }

    try {
      controller.isLoading.value = true;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          controller.isLoading.value = false;
          _showErrorSnackBar("Location permissions are denied");
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        controller.isLoading.value = false;
        _showErrorSnackBar(
          "Location permissions are permanently denied, please enable from settings.",
        );
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      double distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        controller.officeLat.value,
        controller.officeLng.value,
      );

      bool inOffice = distance <= controller.officeRadius.value;
      final officeUnset = controller.officeLat.value == 0 &&
          controller.officeLng.value == 0;
      if (officeUnset) {
        inOffice = true;
      }

      if (!inOffice && controller.isAutoTime.value) {
        controller.isLoading.value = false;
        _showErrorSnackBar("Outside office range!");
        return;
      }

      final uid = widget.kioskEmployeeUid ?? AppSession.userId!;
      DateTime now = DateTime.now();

      /// Laravel login does not set Firebase Auth; Firestore rules deny `users`/`attendance`.
      /// With an API token, attendance is recorded on the server via `mark-with-face`.
      final useApiAttendance = LaravelClientApiService.hasBearerToken;

      if (useApiAttendance && widget.recordId == null && _faceImage != null) {
        final targetId = _selectedLaravelEmployeeId;
        if (targetId == null) {
          controller.isLoading.value = false;
          _showErrorSnackBar('Select an employee first.');
          return;
        }
        Map<String, dynamic>? facesPayload;
        try {
          facesPayload =
              await LaravelClientApiService.fetchEmployeeFaces(myOnly: false);
          if (!_serverEmployeeReadyForMark(facesPayload, targetId)) {
            controller.isLoading.value = false;
            _showErrorSnackBar(
              'This employee has no mobile (TFLite) face on the server — a web-only registration does not match the camera. '
              'Use ☰ Register employee face from this app for them again, then save attendance.',
            );
            return;
          }
        } catch (e) {
          debugPrint('Attendance employee-faces pre-check skipped: $e');
        }
        try {
          final emb =
              await FaceMatchService.embeddingFromFile(File(_faceImage!.path));

          if (facesPayload != null) {
            final dist = _minLiveToStoredRegistrationDistance(
              facesPayload,
              targetId,
              emb,
            );
            if (dist != null &&
                dist >= FaceMatchService.embeddingMatchMaxL2Distance) {
              controller.isLoading.value = false;
              _showErrorSnackBar(
                'This photo does not match the saved mobile profile for this employee '
                '(on-device distance ${dist.toStringAsFixed(3)}; need < ${FaceMatchService.embeddingMatchMaxL2Distance}). '
                'Match lighting and angle to registration, or re-register in ☰.',
              );
              return;
            }
          }

          final apiResult = await LaravelClientApiService.markAttendanceWithFace(
            embedding: emb,
            employeeId: targetId,
          );
          if (!mounted) return;
          final ok = apiResult['success'] == true;
          controller.isLoading.value = false;
          if (ok) {
            Navigator.pop(context);
            ScaffoldMessenger.of(Get.overlayContext!).showSnackBar(
              SnackBar(
                content: Text(_markAttendanceSuccessUserMessage(apiResult)),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
              ),
            );
            return;
          }
          _showErrorSnackBar(
            _friendlyMarkFaceError(
              apiResult['message']?.toString() ?? 'Attendance was not recorded.',
            ),
          );
          return;
        } on LaravelUnauthorizedException {
          controller.isLoading.value = false;
          return;
        } on LaravelClientApiException catch (e) {
          controller.isLoading.value = false;
          if (e.clientIssue == kFlutterClientIssueNativeMlCannotMatchWeb &&
              mounted) {
            Get.toNamed(RegisterFaceScreen.pageId);
            return;
          }
          final errText = e.code == kFaceEmployeeMismatchCode
              ? e.message
              : _friendlyMarkFaceError(e.message);
          _showErrorSnackBar(errText);
          return;
        } catch (e) {
          controller.isLoading.value = false;
          _showErrorSnackBar('Error: $e');
          return;
        }
      }

      String? cloudinaryFaceUrl;
      if (_requireFace && _faceImage != null) {
        final userSnap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        final userData = userSnap.data();
        final rawEmb = userData?['faceEmbedding'] as List<dynamic>?;
        List<double>? registeredEmbedding;
        if (rawEmb != null && rawEmb.length == 128) {
          registeredEmbedding =
              rawEmb.map((e) => (e as num).toDouble()).toList();
        }
        final registeredUrl = userData?['registeredFaceUrl'] as String?;

        if (registeredEmbedding == null &&
            (registeredUrl == null || registeredUrl.isEmpty)) {
          controller.isLoading.value = false;
          _showErrorSnackBar(
            'Your face must be registered first. Ask your admin (☰ → Register employee face).',
          );
          return;
        }

        try {
          final bool matches;
          if (registeredEmbedding != null) {
            matches = await FaceMatchService.matchCapturedToRegisteredEmbedding(
              capturedImageFile: File(_faceImage!.path),
              registeredEmbedding: registeredEmbedding,
            );
          } else {
            matches = await FaceMatchService.registeredFaceMatches(
              capturedImageFile: File(_faceImage!.path),
              registeredImageUrl: registeredUrl!,
            );
          }
          if (!matches) {
            controller.isLoading.value = false;
            _showErrorSnackBar(
              'Face does not match your registered profile. Retake in good light.',
            );
            return;
          }
        } catch (e) {
          controller.isLoading.value = false;
          _showErrorSnackBar('Face check failed: $e');
          return;
        }

        try {
          cloudinaryFaceUrl =
              await uploadImageToCloudinary(File(_faceImage!.path));
        } catch (e) {
          controller.isLoading.value = false;
          _showErrorSnackBar('Photo upload failed: $e');
          return;
        }
      }

      if (widget.recordId == null) {
        final data = <String, dynamic>{
          'uid': uid,
          'name': nameController.text.trim(),
          'clockInTime': now.toIso8601String(),
          'clockOutTime': null,
          'locationVerified': inOffice,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'totalHours': "00:00",
          'timestamp': FieldValue.serverTimestamp(),
        };
        if (_isEmployee) {
          data['captureMode'] = 'image';
        }
        if (_requireFace) {
          data['faceAttendanceVerified'] = true;
          if (cloudinaryFaceUrl != null) {
            data['faceImageUrl'] = cloudinaryFaceUrl;
          }
        }
        if (widget.kioskEmployeeUid != null) {
          data['kioskManualPick'] = true;
          data['markedByUid'] = AppSession.userId!;
        }
        await FirebaseFirestore.instance.collection('attendance').add(data);
      } else {
        DateTime clockIn = controller.selectedClockIn.value;
        Duration diff = now.difference(clockIn);
        if (diff.isNegative) diff = Duration.zero;

        int totalMinutes = diff.inMinutes;
        String formattedTotalHours =
            "${(totalMinutes ~/ 60).toString().padLeft(2, '0')}:${(totalMinutes % 60).toString().padLeft(2, '0')}";

        final update = <String, dynamic>{
          'clockOutTime': now.toIso8601String(),
          'totalHours': formattedTotalHours,
          'checkOutLat': position.latitude,
          'checkOutLong': position.longitude,
        };
        if (_isEmployee) {
          update['captureModeCheckout'] = 'image';
        }
        if (_requireFace) {
          update['faceCheckOutVerified'] = true;
          if (cloudinaryFaceUrl != null) {
            update['checkOutFaceImageUrl'] = cloudinaryFaceUrl;
          }
        }
        await FirebaseFirestore.instance
            .collection('attendance')
            .doc(widget.recordId)
            .update(update);
      }

      controller.isLoading.value = false;

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(Get.overlayContext!).showSnackBar(
          SnackBar(
            content: Text(widget.recordId == null
                ? "Check-in Successful!"
                : "Check-out Successful!"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      controller.isLoading.value = false;
      debugPrint("Error: $e");
      _showErrorSnackBar("Error: $e");
    }
  }

  /// Prefer server `employee` name/code + `message` (Epfosys API contract).
  String _markAttendanceSuccessUserMessage(Map<String, dynamic> apiResult) {
    final msg = apiResult['message']?.toString().trim();
    final emp = apiResult['employee'];
    if (emp is Map) {
      final m = Map<String, dynamic>.from(emp);
      final name = m['name']?.toString().trim() ?? '';
      final code = m['employee_code']?.toString().trim() ?? '';
      if (name.isNotEmpty) {
        final who = code.isNotEmpty ? '$name ($code)' : name;
        if (msg != null && msg.isNotEmpty) {
          return '$msg\n$who';
        }
        return 'Attendance recorded for $who.';
      }
    }
    return msg ?? 'Attendance recorded.';
  }

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }
}
