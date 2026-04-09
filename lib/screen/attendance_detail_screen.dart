import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connect_now/utils/validator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import '../constant/color_config.dart';
import '../constant/text_style.dart';
import '../controller/attendance_controller.dart';
import 'package:intl/intl.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../controller/attendance_controller.dart';


import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/attendance_controller.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/attendance_controller.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/attendance_controller.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/attendance_controller.dart';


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

  // યુઝરના પ્રોફાઇલમાંથી નામ લાવવા માટે
  Future<void> _fetchUserName() async {
    try {
      String uid = FirebaseAuth.instance.currentUser!.uid;
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (userDoc.exists) {
        setState(() { nameController.text = userDoc.get('name') ?? ""; });
      }
    } catch (e) { debugPrint("Error: $e"); }
  }

  // એડિટ મોડમાં જૂનો ડેટા લાવવા માટે
  Future<void> _fetchExistingRecord() async {
    try {
      var doc = await FirebaseFirestore.instance.collection('attendance').doc(widget.recordId).get();
      if (doc.exists) {
        var data = doc.data()!;
        setState(() {
          nameController.text = data['name'] ?? "";
          if (data['clockInTime'] != null) {
            controller.selectedClockIn.value = DateTime.parse(data['clockInTime']);
          }
        });
      }
    } catch (e) { debugPrint("Error: $e"); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recordId == null ? "Add Attendance" : "Edit Attendance", style: CustomTextStyle.appBarText),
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
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 20),
              Obx(() => SwitchListTile(
                title: const Text("Auto System Time"),
                value: controller.isAutoTime.value,
                onChanged: controller.userRole.value == 'admin' ? (val) => controller.toggleTimeMode(val) : null,
              )),
              const SizedBox(height: 40),
              Obx(() {
                bool loading = controller.isLoading.value;
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: loading ? Colors.grey : ColorsConfig.blueBorderColor,
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: loading ? null : () => _handleSave(),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(widget.recordId == null ? "SAVE ATTENDANCE" : "UPDATE ATTENDANCE",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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

    try {
      controller.isLoading.value = true;

      // ૧. લોકેશન પરમિશન ચેક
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
        _showErrorSnackBar("Location permissions are permanently denied, please enable from settings.");
        return;
      }

      // ૨. વર્તમાન લોકેશન મેળવો
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      // ૩. ઓફિસ લોકેશન સાથે અંતર માપો
      double distance = Geolocator.distanceBetween(
          position.latitude, position.longitude,
          controller.officeLat.value, controller.officeLng.value);

      bool inOffice = distance <= controller.officeRadius.value;

      if (!inOffice && controller.isAutoTime.value) {
        controller.isLoading.value = false;
        _showErrorSnackBar("Outside office range!");
        return;
      }

      // --- ડેટાબેઝ સેવિંગ લોજિક ---
      String uid = FirebaseAuth.instance.currentUser!.uid;
      DateTime now = DateTime.now();

      if (widget.recordId == null) {
        await FirebaseFirestore.instance.collection('attendance').add({
          'uid': uid,
          'name': nameController.text.trim(),
          'clockInTime': now.toIso8601String(),
          'clockOutTime': null,
          'locationVerified': inOffice,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'totalHours': "00:00",
          'timestamp': FieldValue.serverTimestamp(),
        });
      } else {
        DateTime clockIn = controller.selectedClockIn.value;
        Duration diff = now.difference(clockIn);
        if (diff.isNegative) diff = Duration.zero;

        int totalMinutes = diff.inMinutes;
        String formattedTotalHours = "${(totalMinutes ~/ 60).toString().padLeft(2, '0')}:${(totalMinutes % 60).toString().padLeft(2, '0')}";

        await FirebaseFirestore.instance.collection('attendance').doc(widget.recordId).update({
          'clockOutTime': now.toIso8601String(),
          'totalHours': formattedTotalHours,
          'checkOutLat': position.latitude,
          'checkOutLong': position.longitude,
        });
      }

      controller.isLoading.value = false;

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(Get.overlayContext!).showSnackBar(
          SnackBar(
            content: Text(widget.recordId == null ? "Check-in Successful!" : "Check-out Successful!"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

    } catch (e) {
      controller.isLoading.value = false; // એરર આવે તો લોડર બંધ કરો
      debugPrint("Error: $e");
      _showErrorSnackBar("Error: $e");
    }
  }

  // સહાયક ફંક્શન સ્નેકબાર માટે
  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }
}