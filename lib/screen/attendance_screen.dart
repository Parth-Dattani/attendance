import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/constant/text_style.dart';
import 'package:flutter/material.dart';

import '../controller/attendance_controller.dart';
import '../database/db_helper.dart';
import 'attendance_detail_screen.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'attendance_detail_screen.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/attendance_controller.dart';
import 'attendance_detail_screen.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../controller/attendance_controller.dart';
import 'attendance_detail_screen.dart';


class AttendanceScreen extends GetView<AttendanceController> {
  static const pageId = "/AttendanceScreen";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
          backgroundColor: ColorsConfig.appColor,
          elevation: 0,
          title: Text(controller.userRole.value == 'admin' ? 'Admin Dashboard' : 'User Attendance',
              style: CustomTextStyle.appBarText),
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: () => controller.logout())
          ]),
      body: Obx(() {
        if (controller.isLoading.value && controller.attendanceList.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          child: Column(
            children: [
              // ૧. રોલ મુજબ હેડર કાર્ડ બતાવો
              controller.userRole.value == 'admin'
                  ? _buildAdminHeader()
                  : _buildUserHeader(),

              // ૨. રોલ મુજબ સ્ટેટ્સ બોક્સ (Admin vs User)
              _buildStatsGrid(),

              // ૩. સાપ્તાહિક ગ્રાફ (બંને માટે)
              _buildWeeklyChart(),

              // ૪. અટેન્ડન્સ લિસ્ટ (એડમિનમાં બધાના નામ દેખાશે)
              _buildAttendanceList(context),
            ],
          ),
        );
      }),
      floatingActionButton: _buildFAB(),
    );
  }

  // એડમિન હેડર: ટીમની સ્થિતિ
  Widget _buildAdminHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.indigo.shade900, ColorsConfig.appColor]),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          const Text("TEAM ATTENDANCE OVERVIEW",
              style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _headerStat("Total", "12", Icons.people), // આ ડેટા ડાયનેમિક કરી શકાય
              _headerStat("Present", "10", Icons.check_circle),
              _headerStat("Absent", "2", Icons.cancel),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 5),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
      ],
    );
  }

  // યુઝર હેડર: વ્યક્તિગત કલાકો
  Widget _buildUserHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [ColorsConfig.appColor, Colors.blue.shade900]),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          const Text("TODAY'S TOTAL WORKING HOURS",
              style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text(controller.todayTotalHours,
              style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // ૪ સ્ટેટ્સ બોક્સ
  Widget _buildStatsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Column(
        children: [
          Row(
            children: [
              _buildStatCard("Present", controller.monthlyPresentDays.toString(), Colors.green),
              const SizedBox(width: 10),
              _buildStatCard("Absent", controller.monthlyAbsentDays.toString(), Colors.red),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildStatCard("Monthly Hrs", controller.monthlyTotalHours, Colors.blue),
              _buildStatCard("Avg Daily", controller.averageDailyHours, Colors.orange),
            ],
          ),
        ],
      ),
    );
  }

  // ગ્રાફ સેક્શન (તમારા ફેવરિટ ગ્રેડિયન્ટ લુકમાં)
  Widget _buildWeeklyChart() {
    return Container(
      height: 250, // કન્ટેનરની ઉંચાઈ ફિક્સ કરી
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
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 10, bottom: 10),
            child: Text(
              "Weekly Analytics",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blueGrey),
            ),
          ),
          // Expanded વિજેટ ગ્રાફને કન્ટેનરની અંદર જ રાખશે
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 15, // સ્કેલ થોડો વધાર્યો જેથી બાર ઉપર અડી ન જાય
                  barTouchData: BarTouchData(enabled: true),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30, // વારના નામ માટે જગ્યા ફિક્સ કરી
                        getTitlesWidget: (value, meta) {
                          List<String> days = ["M", "T", "W", "T", "F", "S", "S"];
                          return SideTitleWidget(
                            meta: meta,
                            space: 5,
                            child: Text(
                              days[value.toInt() % 7],
                              style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: controller.weeklyData.asMap().entries.map((e) {
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value > 15 ? 15 : e.value, // ડેટા લિમિટ સેટ કરી જેથી બહાર ન જાય
                          gradient: LinearGradient(
                            colors: [ColorsConfig.appColor, Colors.blue.shade300],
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
                        )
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

  // અટેન્ડન્સ લિસ્ટ (એડમિનમાં કર્મચારીના નામ સાથે)
  // અટેન્ડન્સ લિસ્ટ (એડમિન માટે એક્શન બટન સાથે)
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
            (formattedDate != DateFormat('dd MMM yyyy').format(DateTime.parse(controller.attendanceList[index - 1]['clockInTime'])));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeader) _buildDateHeader(formattedDate),

            // નવો કાર્ડ લુક
            _buildAdminAttendanceCard(context, record, recordDate),
          ],
        );
      },
    );
  }

  // એડમિન માટે ખાસ એડિટ/ડીલીટ વાળું કાર્ડ
  Widget _buildAdminAttendanceCard(BuildContext context, dynamic record, DateTime recordDate) {
    bool isAdmin = controller.userRole.value == 'admin';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          // ૧. આઇકન સેક્શન
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: record['clockOutTime'] == null ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              record['clockOutTime'] == null ? Icons.timer_outlined : Icons.verified_outlined,
              color: record['clockOutTime'] == null ? Colors.orange : Colors.green,
              size: 24,
            ),
          ),
          const SizedBox(width: 15),

          // ૨. કર્મચારીની વિગતો
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record['name'].toString().toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                ),
                const SizedBox(height: 4),
                Text(
                  "In: ${DateFormat('hh:mm a').format(recordDate)} | Out: ${record['clockOutTime'] != null ? DateFormat('hh:mm a').format(DateTime.parse(record['clockOutTime'])) : 'Pending'}",
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),

          // ૩. કલાક અને પોપ-અપ મેનૂ
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                record['totalHours'] ?? "00:00",
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 15),
              ),
              if (isAdmin)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.grey), // ૩ ટપકા વાળું બટન
                  onSelected: (value) {
                    if (value == 'edit') {
                      Get.toNamed('/AttendanceDetailScreen', arguments: record['id']);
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
                          Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                          SizedBox(width: 10),
                          Text("Delete Record", style: TextStyle(color: Colors.redAccent)),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ડીલીટ કન્ફર્મેશન પોપ-અપ
  void _showDeleteConfirm(String id) {
    Get.defaultDialog(
      title: "Delete Record?",
      middleText: "Are you sure you want to remove this attendance entry?",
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

// Date Header Widget
  Widget _buildDateHeader(String date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
      child: Row(
        children: [
          const Expanded(child: Divider(thickness: 1, endIndent: 10)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(20)),
            child: Text(date, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold, fontSize: 12)),
          ),
          const Expanded(child: Divider(thickness: 1, indent: 10)),
        ],
      ),
    );
  }

  // Floating Action Button
  Widget _buildFAB() {
    return Obx(() {
      if (controller.isLoading.value) return const SizedBox.shrink();
      bool isAdmin = controller.userRole.value == 'admin';
      bool isCheckedIn = controller.isCheckedIn.value;

      return FloatingActionButton.extended(
        backgroundColor: (isAdmin || !isCheckedIn) ? Colors.green : Colors.orange,
        label: Text(isAdmin || !isCheckedIn ? "CHECK IN" : "CHECK OUT", style: const TextStyle(color: Colors.white)),
        icon: Icon(isAdmin || !isCheckedIn ? Icons.add : Icons.logout, color: Colors.white),
        onPressed: () => Get.to(() => AttendanceDetailScreen(recordId: isAdmin ? null : (isCheckedIn ? controller.todayRecordId.value : null))),
      );
    });
  }

  // સહાયક વિજેટ્સ
  Widget _buildStatCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(right: 5),
        decoration: BoxDecoration(color: color.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.2))),
        child: Column(
          children: [
            Text(title, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
            Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  void _showDetailsDialog(BuildContext context, dynamic record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Attendance Details"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _row("Employee", record['name']),
            _row("Clock In", DateFormat('hh:mm a').format(DateTime.parse(record['clockInTime']))),
            _row("Clock Out", record['clockOutTime'] != null ? DateFormat('hh:mm a').format(DateTime.parse(record['clockOutTime'])) : "Pending"),
            _row("Status", record['locationVerified'] ? "In Office" : "Outside"),
          ],
        ),
        actions: [TextButton(onPressed: () => Get.back(), child: const Text("CLOSE"))],
      ),
    );
  }

  Widget _row(String l, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Text("$l: ", style: const TextStyle(fontWeight: FontWeight.bold)), Text(v)]));
}

///working 11-02---11:13
// class AttendanceScreen extends GetView<AttendanceController> {
//   static const pageId = "/AttendanceScreen";
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//           backgroundColor: ColorsConfig.appColor,
//           elevation: 0,
//           title: Text('User Attendance', style: CustomTextStyle.appBarText),
//           iconTheme: const IconThemeData(color: Colors.white),
//           actions: [
//             IconButton(
//                 icon: const Icon(Icons.logout, color: Colors.white),
//                 onPressed: () => controller.logout())
//           ]),
//       body: Obx(() {
//         if (controller.isLoading.value && controller.attendanceList.isEmpty) {
//           return const Center(child: CircularProgressIndicator());
//         }
//
//         // આખા પેજને સ્ક્રોલેબલ બનાવવા માટે SingleChildScrollView
//         return SingleChildScrollView(
//           child: Column(
//             children: [
//               // --- ૧. TODAY'S TOTAL WORKING HOURS ---
//               _buildHeaderCard(),
//
//               // --- ૨. MONTHLY STATS (૪ બોક્સ: Present, Absent, Monthly, Avg) ---
//               _buildMonthlyStats(),
//
//               // --- ૩. WEEKLY ANALYTICS CHART ---
//               _buildWeeklyChart(),
//
//               // --- ૪. GROUPED ATTENDANCE LIST ---
//               _buildGroupedAttendanceList(context),
//             ],
//           ),
//         );
//       }),
//
//       // --- Floating Action Button ---
//       floatingActionButton: Obx(() {
//         if (controller.isLoading.value) return const SizedBox.shrink();
//
//         if (controller.userRole.value == 'admin' || !controller.isCheckedIn.value) {
//           return FloatingActionButton.extended(
//             backgroundColor: Colors.green,
//             label: const Text("CHECK IN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
//             icon: const Icon(Icons.add_circle, color: Colors.white),
//             onPressed: () => Get.to(() => AttendanceDetailScreen()),
//           );
//         } else {
//           return FloatingActionButton.extended(
//             backgroundColor: Colors.orange,
//             label: const Text("CHECK OUT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
//             icon: const Icon(Icons.logout_rounded, color: Colors.white),
//             onPressed: () => Get.to(() => AttendanceDetailScreen(recordId: controller.todayRecordId.value)),
//           );
//         }
//       }),
//     );
//   }
//
//   // હેડર ગ્રેડિયન્ટ કાર્ડ
//   Widget _buildHeaderCard() {
//     return Container(
//       width: double.infinity,
//       margin: const EdgeInsets.all(15),
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [ColorsConfig.appColor, Colors.blue.shade900],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//         borderRadius: BorderRadius.circular(15),
//         boxShadow: [
//           BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(0, 4))
//         ],
//       ),
//       child: Column(
//         children: [
//           const Text("TODAY'S TOTAL WORKING HOURS",
//               style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
//           const SizedBox(height: 10),
//           Text(
//             controller.todayTotalHours,
//             style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
//           ),
//           const SizedBox(height: 12),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               const Icon(Icons.calendar_month, color: Colors.white60, size: 16),
//               const SizedBox(width: 8),
//               Text(
//                 DateFormat('EEEE, dd MMM yyyy').format(DateTime.now()),
//                 style: const TextStyle(color: Colors.white60, fontSize: 14),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   // ૪ સ્ટેટ્સ બોક્સ સેક્શન
//   Widget _buildMonthlyStats() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               _buildStatCard("Present", controller.monthlyPresentDays.toString(), Colors.green),
//               const SizedBox(width: 10),
//               _buildStatCard("Absent", controller.monthlyAbsentDays.toString(), Colors.red),
//             ],
//           ),
//           const SizedBox(height: 10),
//           Row(
//             children: [
//               _buildStatCard("Monthly Hrs", controller.monthlyTotalHours, Colors.blue),
//               const SizedBox(width: 10),
//               _buildStatCard("Avg Daily", controller.averageDailyHours, Colors.orange),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   // સાપ્તાહિક બાર ચાર્ટ
//   Widget _buildWeeklyChart() {
//     return Container(
//       height: 200,
//       margin: const EdgeInsets.all(15),
//       padding: const EdgeInsets.all(15),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(15),
//         boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text(
//             "Weekly Analytics",
//             style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
//           ),
//           const SizedBox(height: 15),
//           Expanded(
//             child: BarChart(
//               BarChartData(
//                 alignment: BarChartAlignment.spaceAround,
//                 maxY: 12,
//                 barTouchData: BarTouchData(
//                   enabled: true,
//                   touchTooltipData: BarTouchTooltipData(
//                     getTooltipColor: (group) => ColorsConfig.appColor,
//                     getTooltipItem: (group, groupIndex, rod, rodIndex) {
//                       return BarTooltipItem(
//                         "${rod.toY.toStringAsFixed(1)}h",
//                         const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
//                       );
//                     },
//                   ),
//                 ),
//                 titlesData: FlTitlesData(
//                   show: true,
//                   bottomTitles: AxisTitles(
//                     sideTitles: SideTitles(
//                       showTitles: true,
//                       getTitlesWidget: (value, meta) {
//                         List<String> days = ["M", "T", "W", "T", "F", "S", "S"];
//                         return SideTitleWidget(
//                           meta: meta,
//                           space: 8,
//                           child: Text(
//                             days[value.toInt() % 7],
//                             style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
//                           ),
//                         );
//                       },
//                     ),
//                   ),
//                   leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
//                   topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
//                   rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
//                 ),
//                 gridData: const FlGridData(show: false),
//                 borderData: FlBorderData(show: false),
//                 barGroups: controller.weeklyData.asMap().entries.map((e) {
//                   return BarChartGroupData(
//                     x: e.key,
//                     barRods: [
//                       BarChartRodData(
//                         toY: e.value,
//                         // પાછો ગ્રેડિયન્ટ લુક
//                         gradient: LinearGradient(
//                           colors: [ColorsConfig.appColor, Colors.blue.shade300],
//                           begin: Alignment.bottomCenter,
//                           end: Alignment.topCenter,
//                         ),
//                         width: 15,
//                         borderRadius: BorderRadius.circular(4),
//                         backDrawRodData: BackgroundBarChartRodData(
//                           show: true,
//                           toY: 12,
//                           color: Colors.grey.shade100,
//                         ),
//                       )
//                     ],
//                   );
//                 }).toList(),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   // અટેન્ડન્સ લિસ્ટ (shrinkWrap સાથે)
//   Widget _buildGroupedAttendanceList(BuildContext context) {
//     return ListView.builder(
//       shrinkWrap: true, // કોલમની અંદર સ્ક્રોલ કરવા માટે જરૂરી
//       physics: const NeverScrollableScrollPhysics(), // લિસ્ટનું પોતાનું સ્ક્રોલ બંધ કરો
//       padding: const EdgeInsets.fromLTRB(12, 5, 12, 100),
//       itemCount: controller.attendanceList.length,
//       itemBuilder: (context, index) {
//         final record = controller.attendanceList[index];
//         DateTime recordDate = DateTime.parse(record['clockInTime']);
//         String formattedDate = DateFormat('dd MMM yyyy').format(recordDate);
//
//         bool showHeader = (index == 0) ||
//             (formattedDate != DateFormat('dd MMM yyyy').format(DateTime.parse(controller.attendanceList[index - 1]['clockInTime'])));
//
//         return Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             if (showHeader) _buildDateHeader(formattedDate),
//             _buildAttendanceCard(context, record, recordDate),
//           ],
//         );
//       },
//     );
//   }
//
//   // તારીખનું હેડર
//   Widget _buildDateHeader(String date) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 10),
//       child: Row(
//         children: [
//           const Expanded(child: Divider(thickness: 1, endIndent: 10)),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//             decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(20)),
//             child: Text(date, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold, fontSize: 12)),
//           ),
//           const Expanded(child: Divider(thickness: 1, indent: 10)),
//         ],
//       ),
//     );
//   }
//
//   // અટેન્ડન્સ કાર્ડ
//   Widget _buildAttendanceCard(BuildContext context, dynamic record, DateTime recordDate) {
//     return Card(
//       elevation: 1.5,
//       margin: const EdgeInsets.symmetric(vertical: 4),
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: ListTile(
//         leading: CircleAvatar(
//           backgroundColor: record['clockOutTime'] == null ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
//           child: Icon(record['clockOutTime'] == null ? Icons.access_time_filled : Icons.verified_user,
//               color: record['clockOutTime'] == null ? Colors.orange : Colors.green),
//         ),
//         title: Text(record['name'].toString().toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
//         subtitle: Text("Time: ${DateFormat('hh:mm a').format(recordDate)}", style: const TextStyle(fontSize: 12)),
//         trailing: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           crossAxisAlignment: CrossAxisAlignment.end,
//           children: [
//             Text(record['totalHours'] ?? "00:00", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 16)),
//             if (record['locationVerified'] == true) const Icon(Icons.location_on, color: Colors.green, size: 16),
//           ],
//         ),
//         onTap: () => showAttendanceDetailsDialog(context, record),
//       ),
//     );
//   }
//
//   // સ્ટેટ્સ કાર્ડ વિજેટ
//   Widget _buildStatCard(String title, String value, Color color) {
//     return Expanded(
//       child: Container(
//         padding: const EdgeInsets.all(12),
//         decoration: BoxDecoration(
//           color: color.withOpacity(0.1),
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(color: color.withOpacity(0.3)),
//         ),
//         child: Column(
//           children: [
//             Text(title, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
//             const SizedBox(height: 5),
//             Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold)),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // ડિટેલ્સ ડાયલોગ
//   void showAttendanceDetailsDialog(BuildContext context, Map<String, dynamic> record) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//         title: const Text("Session Details"),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             _dialogRow(Icons.person, "Employee", record['name']),
//             _dialogRow(Icons.login, "In", DateFormat('hh:mm a').format(DateTime.parse(record['clockInTime']))),
//             _dialogRow(Icons.logout, "Out", record['clockOutTime'] != null ? DateFormat('hh:mm a').format(DateTime.parse(record['clockOutTime'])) : "Pending"),
//             const Divider(),
//             _dialogRow(Icons.timer, "Total", record['totalHours'] ?? "00:00"),
//           ],
//         ),
//         actions: [
//           TextButton(onPressed: () => Get.back(), child: const Text("CLOSE")),
//         ],
//       ),
//     );
//   }
//
//   Widget _dialogRow(IconData icon, String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 6),
//       child: Row(
//         children: [
//           Icon(icon, size: 18, color: Colors.grey),
//           const SizedBox(width: 10),
//           Text("$label: ", style: const TextStyle(fontWeight: FontWeight.bold)),
//           Expanded(child: Text(value)),
//         ],
//       ),
//     );
//   }
// }
