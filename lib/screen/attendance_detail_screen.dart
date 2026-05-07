import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../constant/color_config.dart';
import '../constant/text_style.dart';
import '../controller/attendance_controller.dart';
import '../utils/app_session.dart';
import '../utils/user_role_utils.dart';

class AttendanceDetailScreen extends StatefulWidget {
  final String? recordId;
  final String? kioskEmployeeUid;

  const AttendanceDetailScreen({
    super.key,
    this.recordId,
    this.kioskEmployeeUid,
  });

  @override
  State<AttendanceDetailScreen> createState() => _AttendanceDetailScreenState();
}

class _AttendanceDetailScreenState extends State<AttendanceDetailScreen> {
  final AttendanceController controller = Get.find<AttendanceController>();
  final TextEditingController nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    controller.toggleTimeMode(true);
    _fetchUserInfo();
  }

  Future<void> _fetchUserInfo() async {
    if (widget.recordId == null) {
      final uid = widget.kioskEmployeeUid ?? AppSession.userId!;
      DocumentSnapshot userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (userDoc.exists) {
        setState(() {
          nameController.text = userDoc.get('name') ?? "";
        });
      }
    } else {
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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.recordId == null ? "Mark Attendance" : "Check Out",
          style: const TextStyle(color: Colors.white),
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 30),
              
              const Text(
                "Geofence Verification",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                "Your location will be verified against the office coordinates before marking attendance.",
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              
              const SizedBox(height: 40),
              
              Obx(() {
                bool loading = controller.isLoading.value;
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: loading ? Colors.grey : Colors.green,
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: loading ? null : () => _handleSave(),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          widget.recordId == null ? "CHECK IN" : "CHECK OUT",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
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
    try {
      controller.isLoading.value = true;

      // 1. Location Permission Check
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          controller.isLoading.value = false;
          _showError("Location permissions are denied");
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        controller.isLoading.value = false;
        _showError("Location permissions are permanently denied.");
        return;
      }

      // 2. Get Current Position
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      // 3. Distance Check (Geofencing)
      double distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        controller.officeLat.value,
        controller.officeLng.value,
      );

      bool inOffice = distance <= controller.officeRadius.value;
      
      // If office coordinates are not set, allow marking (for testing)
      if (controller.officeLat.value == 0 && controller.officeLng.value == 0) {
        inOffice = true;
      }

      if (!inOffice) {
        controller.isLoading.value = false;
        _showError("You are outside the office range (${distance.toInt()}m away)");
        return;
      }

      final uid = widget.kioskEmployeeUid ?? AppSession.userId!;
      DateTime now = DateTime.now();

      if (widget.recordId == null) {
        // --- NEW CHECK IN ---
        final data = <String, dynamic>{
          'uid': uid,
          'name': nameController.text.trim(),
          'clockInTime': now.toIso8601String(),
          'clockOutTime': null,
          'locationVerified': true,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'totalHours': "00:00",
          'timestamp': FieldValue.serverTimestamp(),
        };
        await FirebaseFirestore.instance.collection('attendance').add(data);
      } else {
        // --- CHECK OUT ---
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
        await FirebaseFirestore.instance
            .collection('attendance')
            .doc(widget.recordId)
            .update(update);
      }

      controller.isLoading.value = false;
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.recordId == null ? "Checked In Successfully" : "Checked Out Successfully"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      controller.isLoading.value = false;
      _showError("Error: $e");
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }
}
