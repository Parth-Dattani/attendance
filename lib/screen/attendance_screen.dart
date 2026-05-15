import 'package:connect_now/constant/color_config.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/attendance_controller.dart';
import '../utils/user_role_utils.dart';
import '../utils/utils.dart';
import 'attendance_detail_screen.dart';

class AttendanceScreen extends GetView<AttendanceController> {
  static const pageId = "/AttendanceScreen";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: ColorsConfig.appColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text("Attendance List",
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.attendanceList.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return RefreshIndicator(
          onRefresh: () => controller.fetchAttendanceFromMySQL(),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(15, 15, 15, 100),
            itemCount: controller.attendanceList.length,
            itemBuilder: (context, index) {
              final record = controller.attendanceList[index];

              // MySQL કોલમ મુજબ clock_in વાપરો
              if (record['clock_in'] == null) return const SizedBox();

              DateTime recordDate = DateTime.parse(record['clock_in'].toString());
              String formattedDate = DateFormat('dd MMM yyyy').format(recordDate);

              bool showHeader = (index == 0) ||
                  (formattedDate != DateFormat('dd MMM yyyy').format(
                    DateTime.parse(controller.attendanceList[index - 1]['clock_in'].toString()),
                  ));

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showHeader) _buildDateHeader(formattedDate),
                  _buildAttendanceRecordCard(context, record, recordDate),
                ],
              );
            },
          ),
        );
      }),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildAttendanceRecordCard(BuildContext context, dynamic record, DateTime recordDate) {
    final isAdmin = controller.userRole.value == 'admin';
    final bool pending = record['clock_out'] == null || record['clock_out'] == "NULL";

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: const Color(0xFFF9FAFE),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        leading: CircleAvatar(
          backgroundColor: pending ? const Color(0xFFFFF4E5) : const Color(0xFFE8F5E9),
          child: Icon(pending ? Icons.access_time_filled : Icons.check_circle,
              color: pending ? Colors.orange : Colors.green, size: 22),
        ),
        title: Text((record['name'] ?? AppSession.userName ?? 'USER').toString().toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF333333))),
        subtitle: Text("In: ${DateFormat('hh:mm a').format(recordDate)}",
            style: const TextStyle(color: Color(0xFFA0A0A0), fontSize: 11)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(record['total_hours']?.toString() ?? "00:00",
                style: const TextStyle(color: Color(0xFF40BBFE), fontWeight: FontWeight.bold, fontSize: 15)),
            if (isAdmin) ...[
              const SizedBox(width: 8),
              const Icon(Icons.more_vert, color: Color(0xFFD0D0D0)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDateHeader(String date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Divider(color: Color(0xFFEEEEEE)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFFEBEBEB), borderRadius: BorderRadius.circular(20)),
            child: Text(date, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF9E9E9E))),
          ),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return Obx(() {
      final bool isAdmin = isAdminLikeRole(controller.userRole.value);
      bool isCheckedIn = controller.isCheckedIn.value;

      return FloatingActionButton.extended(
        backgroundColor: const Color(0xFF4CAF50),
        label: Text(
          isAdmin || !isCheckedIn ? "CHECK IN" : "CHECK OUT",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        icon: Icon(
          isAdmin || !isCheckedIn ? Icons.add : Icons.logout,
          color: Colors.white,
        ),
        onPressed: () {
          if (isAdmin) {
            //Get.to(() => const FaceScanKioskScreen());
          } else {
            Get.to(() => AttendanceDetailScreen(recordId: isCheckedIn ? controller.todayRecordId.value : null));
          }
        },
      );
    });
  }
}
