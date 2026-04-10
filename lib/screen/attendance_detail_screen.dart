import 'dart:io';

import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../constant/color_config.dart';
import '../constant/text_style.dart';
import '../controller/attendance_controller.dart';
import '../service/cloudinary_upload_service.dart';
import '../service/face_match_service.dart';
import 'face_capture_screen.dart';

class AttendanceDetailScreen extends StatefulWidget {
  final String? recordId;
  AttendanceDetailScreen({this.recordId});

  @override
  State<AttendanceDetailScreen> createState() => _AttendanceDetailScreenState();
}

class _AttendanceDetailScreenState extends State<AttendanceDetailScreen> {
  final AttendanceController controller = Get.find<AttendanceController>();
  final TextEditingController nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  XFile? _faceImage;

  bool get _isEmployee => controller.userRole.value != 'admin';
  /// Employees must always capture face + match registered photo (no "Normal" bypass).
  bool get _requireFace => _isEmployee;

  @override
  void initState() {
    super.initState();
    controller.toggleTimeMode(true);

    if (widget.recordId == null) {
      _fetchUserName();
    } else {
      _fetchExistingRecord();
    }
  }

  Future<void> _fetchUserName() async {
    try {
      String uid = FirebaseAuth.instance.currentUser!.uid;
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
                    onChanged: controller.userRole.value == 'admin'
                        ? (val) => controller.toggleTimeMode(val)
                        : null,
                  )),
              Obx(() {
                if (!_isEmployee) return const SizedBox.shrink();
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
                          ? 'You must capture your face; it must match the photo you registered (☰ → Register face). Another person’s face will not pass.'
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

    if (_requireFace && _faceImage == null) {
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

      if (!inOffice && controller.isAutoTime.value) {
        controller.isLoading.value = false;
        _showErrorSnackBar("Outside office range!");
        return;
      }

      String uid = FirebaseAuth.instance.currentUser!.uid;
      DateTime now = DateTime.now();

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
            'Register your face first: menu (☰) → Register face.',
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

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }
}
