import 'package:connect_now/controller/controller.dart';
import 'package:connect_now/screen/screen.dart';
import 'package:connect_now/widgets/custom_drawer.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../constant/color_config.dart';
import '../utils/utils.dart';
import '../widgets/common_loader.dart';

class HomeScreen extends GetView<HomeController> {
  static const pageId = "/HomeScreen";

  final attendanceController = Get.find<AttendanceController>();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final role = controller.userRole.value;
      final isAdmin = role == 'admin' || role == 'super_admin';

      return CommonLoader(
        isLoading: controller.isLoading.value || attendanceController.isLoading.value,
        body: Scaffold(
          key: _scaffoldKey,
          backgroundColor: Colors.white,
          drawer: const CommonDrawer(),
          appBar: AppBar(
            backgroundColor: ColorsConfig.appColor,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.menu, color: Colors.white),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            title: Text(
              isAdmin ? "Admin Dashboard" : "User Attendance",
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: controller.logout,
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 15),

                  // 4 Stats Cards (Symmetric Grid)
                  _buildStatsGrid(isAdmin),

                  const SizedBox(height: 5),

                  // Weekly Analytics Box
                  _buildWeeklyChart(),

                  const SizedBox(height: 5),

                  // Date Divider
                  _buildDateDivider(),

                  // Attendance List
                  _buildAttendanceList(context, isAdmin),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
          floatingActionButton: _buildFAB(isAdmin),
        ),
      );
    });
  }

  Widget _buildStatsGrid(bool isAdmin) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Column(
        children: [
          Row(
            children: [
              _buildStatCard(isAdmin ? "Present (today)" : "Present",
                  isAdmin ? attendanceController.adminTodayDistinctPresent.toString() : attendanceController.monthlyPresentDays.toString(),
                  const Color(0xFFF1F8F1), const Color(0xFF4CAF50)),
              const SizedBox(width: 10),
              _buildStatCard(isAdmin ? "Absent (today)" : "Absent",
                  isAdmin ? attendanceController.adminTodayAbsentCount.toString() : attendanceController.monthlyAbsentDays.toString(),
                  const Color(0xFFFFF1F1), const Color(0xFFE57373)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildStatCard("Monthly Hrs", attendanceController.monthlyTotalHours, const Color(0xFFF0F7FF), const Color(0xFF40BBFE)),
              const SizedBox(width: 10),
              _buildStatCard("Avg Daily", attendanceController.averageDailyHours, const Color(0xFFFFF8F0), const Color(0xFFFFB74D)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color bgColor, Color textColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 22),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChart() {
    return Container(
      height: 250,
      margin: const EdgeInsets.all(15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Weekly Analytics", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF7F8C99))),
          const SizedBox(height: 25),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 12,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        const days = ["M", "T", "W", "T", "F", "S", "S"];
                        return SideTitleWidget(meta: meta, child: Text(days[value.toInt() % 7], style: const TextStyle(color: Color(0xFFC1CCD6), fontSize: 10, fontWeight: FontWeight.bold)));
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: attendanceController.weeklyData.asMap().entries.map((e) {
                  return BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value > 12 ? 12 : (e.value == 0 ? 0 : e.value),
                        color: const Color(0xFFF2F2F2),
                        width: 8,
                        borderRadius: BorderRadius.circular(2),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: 12,
                          color: const Color(0xFFF9F9F9),
                        ),
                      )
                    ]
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Divider(indent: 20, endIndent: 20, color: Color(0xFFEEEEEE)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFFEBEBEB), borderRadius: BorderRadius.circular(20)),
            child: Text(DateFormat('dd MMM yyyy').format(DateTime.now()), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF9E9E9E))),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceList(BuildContext context, bool isAdmin) {
    return Obx(() => ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      itemCount: attendanceController.attendanceList.length,
      itemBuilder: (context, i) {
        final record = attendanceController.attendanceList[i];

        // ૧. જો clock_in નલ હોય તો આઈટમ ન બતાવો અથવા ડિફોલ્ટ વેલ્યુ આપો
        if (record['clock_in'] == null) return const SizedBox();

        // ૨. ચેક કરો કે ચેક-આઉટ બાકી છે કે નહીં
        final isPending = record['clock_out'] == null || record['clock_out'] == "NULL";

        return GestureDetector(
          onTap: () => _showAttendanceDetails(context, record),
          child: Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            color: const Color(0xFFF9FAFE),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
              leading: Icon(isPending ? Icons.access_time : Icons.check_circle,
                  color: isPending ? Colors.orange : Colors.green),
              // ૩. નામ માટે પણ નલ ચેક
              title: Text(
                  (record['name'] ?? AppSession.userName ?? 'USER').toString().toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF333333))
              ),
              // ૪. તારીખ અને સમયમાં ટ્રાય-કેચ વાપરો જેથી ફોર્મેટિંગ એરર ન આવે
              subtitle: Text(
                  "Time: ${_formatTime(record['clock_in'])}",
                  style: const TextStyle(color: Color(0xFFA0A0A0), fontSize: 11)
              ),
              trailing: Text(
                  record['total_hours']?.toString() ?? "00:00",
                  style: const TextStyle(color: Color(0xFF40BBFE), fontWeight: FontWeight.bold, fontSize: 15)
              ),
            )
          ),
        );
      },
    ));
  }

  Widget _buildFAB(bool isAdmin) {
    return Obx((){
      bool isCheckedIn = attendanceController.isCheckedIn.value;
      return FloatingActionButton.extended(
        onPressed: () {
          if (isAdmin) {
            //Get.to(() => const FaceScanKioskScreen());
          } else {
            Get.to(() => AttendanceDetailScreen(
                recordId: isCheckedIn
                    ? attendanceController.todayRecordId.value
                    : null));
          }
        },
        label: Text(
          isAdmin ? "KIOSK" : (isCheckedIn ? "CHECK OUT" : "CHECK IN"),),
        icon: Icon(
          isAdmin ? Icons.camera_alt : (isCheckedIn ? Icons.logout : Icons.add),
          color: Colors.white,
        ),
        backgroundColor: isCheckedIn ? Colors.redAccent : const Color(0xFF4CAF50),
      );
    });
  }

  String _formatTime(dynamic dateTimeStr) {
    if (dateTimeStr == null) return "--:--";
    try {
      return DateFormat('hh:mm a').format(DateTime.parse(dateTimeStr.toString()));
    } catch (e) {
      return "--:--";
    }
  }

  void _showAttendanceDetails(BuildContext context, Map<String, dynamic> record) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Text("Attendance Details",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow("Date", DateFormat('dd MMM yyyy').format(DateTime.parse(record['clock_in']))),
              const Divider(),
              _detailRow("Check In", _formatTime(record['clock_in'])),
              const SizedBox(height: 8),
              _detailRow("Check Out", record['clock_out'] != null ? _formatTime(record['clock_out']) : "Pending"),
              const SizedBox(height: 8),
              _detailRow("Total Hours", record['total_hours'] ?? "00:00:00"),
              if (record['lat'] != null) ...[
                const SizedBox(height: 8),
                _detailRow("Location", "${record['lat']}, ${record['lng']}"),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CLOSE", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

// પોપ-અપમાં એક લાઈન બતાવવા માટે હેલ્પર
  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text("$label:", style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
      ],
    );
  }
}

