import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/constant/text_style.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/attendance_controller.dart';
import '../widgets/custom_drawer.dart';
import 'attendance_detail_screen.dart';

class AttendanceScreen extends GetView<AttendanceController> {
  static const pageId = "/AttendanceScreen";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      drawer: const CommonDrawer(),
      appBar: AppBar(
        backgroundColor: ColorsConfig.appColor,
        elevation: 0,
        leading: Builder(
          builder: (ctx) => IconButton(
            onPressed: () => Scaffold.of(ctx).openDrawer(),
            icon: const Icon(Icons.menu, color: Colors.white),
            tooltip: 'Menu',
          ),
        ),
        title: Text(
          controller.userRole.value == 'admin'
              ? 'Admin Dashboard'
              : 'User Attendance',
          style: CustomTextStyle.appBarText,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => controller.logout(),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.attendanceList.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          child: Column(
            children: [
              if (controller.userRole.value != 'admin') _buildUserHeader(),
              if (controller.userRole.value == 'admin') ...[
                const SizedBox(height: 12),
                _buildStatsGrid(),
                _buildWeeklyChart(),
              ],
              if (controller.attendanceList.isEmpty &&
                  !controller.isLoading.value)
                _buildEmptyState()
              else
                _buildAttendanceList(context),
            ],
          ),
        );
      }),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildUserHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [ColorsConfig.appColor, Colors.blue.shade900],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            "TODAY'S TOTAL WORKING HOURS",
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            controller.todayTotalHours,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.calendar_month, color: Colors.white60, size: 18),
              const SizedBox(width: 8),
              Text(
                DateFormat('EEEE, dd MMM yyyy').format(DateTime.now()),
                style: const TextStyle(color: Colors.white60, fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Column(
        children: [
          Row(
            children: [
              _buildStatCard(
                controller.userRole.value == 'admin'
                    ? "Present (today)"
                    : "Present",
                controller.userRole.value == 'admin'
                    ? controller.adminTodayDistinctPresent.toString()
                    : controller.monthlyPresentDays.toString(),
                Colors.green,
              ),
              const SizedBox(width: 10),
              _buildStatCard(
                controller.userRole.value == 'admin'
                    ? "Absent (today)"
                    : "Absent",
                controller.userRole.value == 'admin'
                    ? controller.adminTodayAbsentCount.toString()
                    : controller.monthlyAbsentDays.toString(),
                Colors.red,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildStatCard(
                "Monthly Hrs",
                controller.monthlyTotalHours,
                Colors.blue,
              ),
              const SizedBox(width: 10),
              _buildStatCard(
                "Avg Daily",
                controller.averageDailyHours,
                Colors.orange,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart() {
    return Container(
      height: 250,
      margin: const EdgeInsets.all(15),
      padding: const EdgeInsets.fromLTRB(10, 20, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 10, bottom: 10),
            child: Text(
              "Weekly Analytics",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 15,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => ColorsConfig.appColor,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${rod.toY.toStringAsFixed(1)} h',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          const days = ["M", "T", "W", "T", "F", "S", "S"];
                          return SideTitleWidget(
                            meta: meta,
                            space: 5,
                            child: Text(
                              days[value.toInt() % 7],
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: controller.weeklyData.asMap().entries.map((e) {
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value > 15 ? 15 : e.value,
                          gradient: LinearGradient(
                            colors: [
                              ColorsConfig.appColor,
                              Colors.blue.shade300,
                            ],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                          width: 16,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(6),
                            topRight: Radius.circular(6),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: 15,
                            color: Colors.grey.shade100,
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 100),
      child: Column(
        children: [
          Icon(Icons.event_note_rounded, size: 72, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            "No attendance records yet",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "Tap Check In to start your first entry.",
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceList(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 100),
      itemCount: controller.attendanceList.length,
      itemBuilder: (context, index) {
        final record = controller.attendanceList[index];
        DateTime recordDate = DateTime.parse(record['clockInTime']);
        String formattedDate = DateFormat('dd MMM yyyy').format(recordDate);

        bool showHeader = (index == 0) ||
            (formattedDate !=
                DateFormat('dd MMM yyyy').format(
                  DateTime.parse(
                    controller.attendanceList[index - 1]['clockInTime'],
                  ),
                ));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeader) _buildDateHeader(formattedDate),
            _buildAttendanceRecordCard(context, record, recordDate),
          ],
        );
      },
    );
  }

  Widget _buildAttendanceRecordCard(
    BuildContext context,
    dynamic record,
    DateTime recordDate,
  ) {
    final isAdmin = controller.userRole.value == 'admin';
    final pending = record['clockOutTime'] == null;
    final verified = record['locationVerified'] == true;

    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        onTap: () => _showDetailsDialog(context, record),
        leading: CircleAvatar(
          backgroundColor: pending
              ? Colors.orange.withOpacity(0.12)
              : Colors.green.withOpacity(0.12),
          child: Icon(
            pending ? Icons.access_time_filled : Icons.check,
            color: pending ? Colors.orange : Colors.green,
            size: 22,
          ),
        ),
        title: Text(
          record['name'].toString().toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Colors.black87,
          ),
        ),
        subtitle: Text(
          "Time: ${DateFormat('hh:mm a').format(recordDate)}",
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  record['totalHours'] ?? "00:00",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                    fontSize: 16,
                  ),
                ),
                if (verified)
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.location_on,
                      color: Colors.green,
                      size: 16,
                    ),
                  ),
              ],
            ),
            if (isAdmin) ...[
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.grey),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    Get.to(
                      () => AttendanceDetailScreen(
                        recordId: record['id']?.toString(),
                      ),
                    );
                  } else if (value == 'delete') {
                    _showDeleteConfirm(record['id']);
                  }
                },
                itemBuilder: (BuildContext context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 20, color: Colors.blueGrey),
                        SizedBox(width: 10),
                        Text("Edit Record"),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline,
                            size: 20, color: Colors.redAccent),
                        SizedBox(width: 10),
                        Text(
                          "Delete Record",
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirm(String id) {
    Get.defaultDialog(
      title: "Delete Record?",
      middleText:
          "Are you sure you want to remove this attendance entry?",
      textConfirm: "Delete",
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      onConfirm: () {
        controller.deleteAttendance(id);
        Get.back();
      },
      textCancel: "Cancel",
    );
  }

  Widget _buildDateHeader(String date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
      child: Row(
        children: [
          const Expanded(child: Divider(thickness: 1, endIndent: 10)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              date,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const Expanded(child: Divider(thickness: 1, indent: 10)),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return Obx(() {
      if (controller.isLoading.value) return const SizedBox.shrink();
      bool isAdmin = controller.userRole.value == 'admin';
      bool isCheckedIn = controller.isCheckedIn.value;

      return FloatingActionButton.extended(
        backgroundColor:
            (isAdmin || !isCheckedIn) ? Colors.green : Colors.orange,
        label: Text(
          isAdmin || !isCheckedIn ? "CHECK IN" : "CHECK OUT",
          style: const TextStyle(color: Colors.white),
        ),
        icon: Icon(
          isAdmin || !isCheckedIn ? Icons.add : Icons.logout,
          color: Colors.white,
        ),
        onPressed: () => Get.to(
          () => AttendanceDetailScreen(
            recordId: isAdmin
                ? null
                : (isCheckedIn ? controller.todayRecordId.value : null),
          ),
        ),
      );
    });
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(right: 5),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetailsDialog(BuildContext context, dynamic record) {
    final verified = record['locationVerified'] == true;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Attendance Details"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _row("Employee", record['name']?.toString() ?? ''),
            _row(
              "Clock In",
              DateFormat('hh:mm a')
                  .format(DateTime.parse(record['clockInTime'])),
            ),
            _row(
              "Clock Out",
              record['clockOutTime'] != null
                  ? DateFormat('hh:mm a')
                      .format(DateTime.parse(record['clockOutTime']))
                  : "Pending",
            ),
            _row("Status", verified ? "In office range" : "Outside / unverified"),
            if (record['captureMode'] != null)
              _row("Check-in type", record['captureMode'].toString()),
            if (record['captureModeCheckout'] != null)
              _row("Check-out type", record['captureModeCheckout'].toString()),
            if (record['faceAttendanceVerified'] == true)
              _row("Face (check-in)", "Verified"),
            if (record['faceCheckOutVerified'] == true)
              _row("Face (check-out)", "Verified"),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text("CLOSE"),
          ),
        ],
      ),
    );
  }

  Widget _row(String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("$l: ", style: const TextStyle(fontWeight: FontWeight.bold)),
            Expanded(child: Text(v)),
          ],
        ),
      );
}
