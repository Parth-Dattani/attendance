import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/constant/text_style.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controller/attendance_controller.dart';
import '../service/laravel_client_api_service.dart';
import '../utils/app_session.dart';
import '../utils/user_role_utils.dart';
import '../widgets/custom_drawer.dart';
import 'attendance_detail_screen.dart';
import 'face_scan_kiosk_screen.dart';

int? _rosterEmployeeId(Map<String, dynamic> m) {
  final v = m['id'] ?? m['employee_id'];
  if (v is int) return v;
  return int.tryParse(v?.toString() ?? '');
}

String _rosterEmployeeName(Map<String, dynamic> m) {
  final n = m['name']?.toString().trim();
  if (n != null && n.isNotEmpty) return n;
  final id = _rosterEmployeeId(m);
  return id != null ? 'Employee #$id' : 'Employee';
}

Future<List<Map<String, dynamic>>> _rosterEmployeesForSession(
  AttendanceController controller,
) async {
  final list = await LaravelClientApiService.fetchEmployees();
  final admin = isAdminLikeRole(controller.userRole.value);
  var rows = list
      .map((e) => Map<String, dynamic>.from(e))
      .where((m) => _rosterEmployeeId(m) != null)
      .toList();
  if (!admin) {
    final mine = AppSession.resolvedEmployeeIdForFaceApi;
    if (mine != null) {
      rows = rows.where((m) => _rosterEmployeeId(m) == mine).toList();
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
  return rows;
}

class AttendanceScreen extends GetView<AttendanceController> {
  static const pageId = "/AttendanceScreen";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LaravelClientApiService.hasBearerToken
          ? const Color(0xFFF0F4F8)
          : Colors.grey[50],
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
          LaravelClientApiService.hasBearerToken
              ? 'Attendance'
              : (isAdminLikeRole(controller.userRole.value)
                  ? 'Admin Dashboard'
                  : 'User Attendance'),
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (LaravelClientApiService.hasBearerToken)
                _buildApiSessionBanner(),
              if (!isAdminLikeRole(controller.userRole.value)) _buildUserHeader(),
              if (isAdminLikeRole(controller.userRole.value)) ...[
                const SizedBox(height: 12),
                _buildStatsGrid(),
                if (!LaravelClientApiService.hasBearerToken)
                  _buildWeeklyChart(),
              ],
              if (LaravelClientApiService.hasBearerToken)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  child: _AttendanceApiEmployeesPanel(controller: controller),
                ),
              if (controller.attendanceList.isEmpty &&
                  !controller.isLoading.value &&
                  !LaravelClientApiService.hasBearerToken)
                _buildEmptyState()
              else if (controller.attendanceList.isNotEmpty)
                _buildAttendanceList(context),
            ],
          ),
        );
      }),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildApiSessionBanner() {
    final name = AppSession.userName?.trim();
    final email = AppSession.userEmail?.trim();
    final line = (name != null && name.isNotEmpty)
        ? 'Signed in as $name'
        : (email != null && email.isNotEmpty ? email : 'API session');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        color: Colors.white,
        elevation: 0,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.cloud_done_rounded,
                    color: ColorsConfig.appColor, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        line,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Select an employee below, then add attendance with face.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
                isAdminLikeRole(controller.userRole.value)
                    ? "Present (today)"
                    : "Present",
                isAdminLikeRole(controller.userRole.value)
                    ? controller.adminTodayDistinctPresent.toString()
                    : controller.monthlyPresentDays.toString(),
                Colors.green,
              ),
              const SizedBox(width: 10),
              _buildStatCard(
                isAdminLikeRole(controller.userRole.value)
                    ? "Absent (today)"
                    : "Absent",
                isAdminLikeRole(controller.userRole.value)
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
    final isAdmin = isAdminLikeRole(controller.userRole.value);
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
      final bool isAdminLike = isAdminLikeRole(controller.userRole.value);
      bool isCheckedIn = controller.isCheckedIn.value;

      return FloatingActionButton.extended(
        backgroundColor:
            (isAdminLike || !isCheckedIn) ? Colors.green : Colors.orange,
        label: Text(
          isAdminLike || !isCheckedIn ? "CHECK IN" : "CHECK OUT",
          style: const TextStyle(color: Colors.white),
        ),
        icon: Icon(
          isAdminLike || !isCheckedIn ? Icons.add : Icons.logout,
          color: Colors.white,
        ),
        onPressed: () {
          if (isAdminLike) {
            Get.to(() => const FaceScanKioskScreen());
            return;
          }
          Get.to(
            () => AttendanceDetailScreen(
              recordId: isCheckedIn ? controller.todayRecordId.value : null,
            ),
          );
        },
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

/// API session: roster from `GET /client/employees` with **Add** → face attendance.
class _AttendanceApiEmployeesPanel extends StatefulWidget {
  const _AttendanceApiEmployeesPanel({required this.controller});

  final AttendanceController controller;

  @override
  State<_AttendanceApiEmployeesPanel> createState() =>
      _AttendanceApiEmployeesPanelState();
}

class _AttendanceApiEmployeesPanelState extends State<_AttendanceApiEmployeesPanel> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _employees = [];
  int? _selectedEmployeeId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await _rosterEmployeesForSession(widget.controller);
      if (!mounted) return;
      setState(() {
        _employees = rows;
        _loading = false;
        if (_selectedEmployeeId == null && rows.isNotEmpty) {
          _selectedEmployeeId = _rosterEmployeeId(rows.first);
        } else if (_selectedEmployeeId != null &&
            !rows.any((m) => _rosterEmployeeId(m) == _selectedEmployeeId)) {
          _selectedEmployeeId =
              rows.isNotEmpty ? _rosterEmployeeId(rows.first) : null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  String _dropdownLabel(Map<String, dynamic> m) {
    final name = _rosterEmployeeName(m);
    final code = m['employee_code']?.toString().trim();
    if (code != null && code.isNotEmpty) return '$name · $code';
    return name;
  }

  void _openAddAttendance() {
    final id = _selectedEmployeeId;
    if (id == null) return;
    Get.to(
      () => AttendanceDetailScreen(
        preselectedLaravelEmployeeId: id,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  ColorsConfig.appColor,
                  ColorsConfig.appColor.withValues(alpha: 0.85),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                const Icon(Icons.groups_rounded, color: Colors.white, size: 26),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Employee',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Choose from the list, then add attendance',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  tooltip: 'Refresh list',
                ),
              ],
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _error!,
                style: TextStyle(color: Colors.red[800], fontSize: 13),
              ),
            )
          else if (_employees.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No employees returned from the API.'),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Select employee',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    key: ValueKey<int?>(_selectedEmployeeId),
                    initialValue: _selectedEmployeeId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                    ),
                    hint: const Text('Choose employee'),
                    items: _employees
                        .map((m) {
                          final id = _rosterEmployeeId(m);
                          if (id == null) return null;
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              _dropdownLabel(m),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        })
                        .whereType<DropdownMenuItem<int>>()
                        .toList(),
                    onChanged: (v) => setState(() => _selectedEmployeeId = v),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed:
                        _selectedEmployeeId == null ? null : _openAddAttendance,
                    icon: const Icon(Icons.face_retouching_natural),
                    label: const Text('Add attendance with face'),
                    style: FilledButton.styleFrom(
                      backgroundColor: ColorsConfig.appColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
