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
      setState(() {
        nameController.text = AppSession.userName ?? "";
      });
    } else {
      setState(() {
        nameController.text = AppSession.userName ?? "Employee";
      });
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
                "Attendance Verification",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                "Click the button below to mark your current location and time in the system.",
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

      // ૧. લોકેશન પરમિશન ચેક
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        controller.isLoading.value = false;
        _showError("Please enable location services");
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          controller.isLoading.value = false;
          _showError("Location permissions are denied");
          return;
        }
      }

      // ૨. કરંટ પોઝિશન મેળવો
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      // ૩. MySQL માં સેવ કરો
      if (widget.recordId == null) {
        await controller.markAttendanceInMySQL(position);
      } else {
        await controller.updateAttendanceInMySQL(position);
      }

      // ૪. સફળતાનો મેસેજ અને નેવિગેશન
      controller.isLoading.value = false;
      Get.back(); // Navigator.pop ની જગ્યાએ Get.back() વાપરો
      _showSuccess(widget.recordId == null ? "Checked In Successfully" : "Checked Out Successfully");

    } catch (e) {
      controller.isLoading.value = false;
      _showError("Error: $e");
    }
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }
}
