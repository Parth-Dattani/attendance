import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/app_session.dart';
import '../utils/user_role_utils.dart';

class AttendanceController extends GetxController {
  var attendanceList = <Map<String, dynamic>>[].obs;
  var isLoading = true.obs;
  var userRole = 'user'.obs;
  var teamUserCount = 0.obs;

  // ઓફિસ લોકેશન સેટિંગ્સ
  var officeLat = 0.0.obs;
  var officeLng = 0.0.obs;
  var officeRadius = 100.0.obs;

  var isCheckedIn = false.obs;
  var selectedClockIn = DateTime.now().obs;
  var todayRecordId = "".obs;

  final String apiUrl = 'http://10.41.216.184/payroll/attendance.php';

  @override
  void onInit() {
    super.onInit();
    if (AppSession.isLoggedIn) {
      refreshData();
    } else {
      isLoading.value = false;
    }
  }

  // ડેટા રિફ્રેશ કરવા માટે
  Future<void> refreshData() async {
    await checkTodayStatusFromMySQL();
    await fetchAttendanceFromMySQL();
  }

  // --- Stats ગણતરી (Getters) ---

  int get monthlyPresentDays {
    DateTime now = DateTime.now();
    return attendanceList.where((r) {
      if (r['clock_in'] == null) return false;
      try {
        DateTime date = DateTime.parse(r['clock_in'].toString());
        return date.month == now.month && date.year == now.year;
      } catch (e) { return false; }
    }).length;
  }

  String get monthlyTotalHours {
    int totalSec = 0;
    DateTime now = DateTime.now();
    for (var r in attendanceList) {
      if (r['clock_in'] != null && r['total_hours'] != null && r['total_hours'] != "NULL") {
        try {
          DateTime date = DateTime.parse(r['clock_in'].toString());
          if (date.month == now.month && date.year == now.year) {
            List<String> p = r['total_hours'].toString().split(':');
            if (p.length >= 2) {
              totalSec += (int.parse(p[0]) * 3600) + (int.parse(p[1]) * 60) + (p.length == 3 ? int.parse(p[2]) : 0);
            }
          }
        } catch (e) {}
      }
    }
    return "${totalSec ~/ 3600}h ${(totalSec % 3600) ~/ 60}m";
  }

  int get monthlyAbsentDays {
    DateTime now = DateTime.now();
    int workingDays = now.day - _getSundaysCount(now);
    int absent = workingDays - monthlyPresentDays;
    return absent < 0 ? 0 : absent;
  }

  int _getSundaysCount(DateTime now) {
    int count = 0;
    for (int i = 1; i <= now.day; i++) {
      if (DateTime(now.year, now.month, i).weekday == DateTime.sunday) count++;
    }
    return count;
  }

  // ૧. સરેરાશ દૈનિક કલાકો (Average Daily Hours)
  String get averageDailyHours {
    int presentDays = monthlyPresentDays;
    if (presentDays == 0) return "0h 0m";

    int totalMinutes = 0;
    DateTime now = DateTime.now();

    for (var record in attendanceList) {
      if (record['clock_in'] != null && record['total_hours'] != null && record['total_hours'] != "NULL") {
        try {
          DateTime date = DateTime.parse(record['clock_in'].toString());
          if (date.month == now.month && date.year == now.year) {
            List<String> parts = record['total_hours'].toString().split(':');
            if (parts.length >= 2) {
              totalMinutes += (int.parse(parts[0]) * 60) + int.parse(parts[1]);
            }
          }
        } catch (e) {}
      }
    }
    int avgMinutes = totalMinutes ~/ presentDays;
    return "${avgMinutes ~/ 60}h ${avgMinutes % 60}m";
  }

  // ૨. વીકલી ચાર્ટ ડેટા (Weekly Analytics)
  List<double> get weeklyData {
    List<double> last7Days = List.filled(7, 0.0);
    DateTime today = DateTime.now();

    for (int i = 0; i < 7; i++) {
      DateTime date = today.subtract(Duration(days: i));
      String dateStr = DateFormat('yyyy-MM-dd').format(date);

      var records = attendanceList.where((r) =>
          r['clock_in'].toString().contains(dateStr)).toList();

      int dailyMinutes = 0;
      for (var r in records) {
        if (r['total_hours'] != null && r['total_hours'] != "NULL") {
          try {
            List<String> p = r['total_hours'].toString().split(':');
            dailyMinutes += (int.parse(p[0]) * 60) + int.parse(p[1]);
          } catch (e) {}
        }
      }
      last7Days[6 - i] = dailyMinutes / 60.0;
    }
    return last7Days;
  }

  // ૩. એડમિન માટે આજના હાજર યુઝર્સ (Admin Stats)
  int get adminTodayDistinctPresent {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final keys = <String>{};
    for (final r in attendanceList) {
      if (r['clock_in'].toString().contains(today)) {
        keys.add(r['firebase_uid'].toString());
      }
    }
    return keys.length;
  }

  // ૪. એડમિન માટે આજના ગેરહાજર યુઝર્સ
  int get adminTodayAbsentCount {
    int totalUsers = teamUserCount.value;
    int absent = totalUsers - adminTodayDistinctPresent;
    return absent < 0 ? 0 : absent;
  }

  // --- API કોલ્સ (MySQL) ---

  Future<void> checkTodayStatusFromMySQL() async {
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        body: jsonEncode({"action": "get_status", "firebase_uid": AppSession.userId}),
      );
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        if (data['status'] == "success") {
          isCheckedIn.value = true;
          selectedClockIn.value = DateTime.parse(data['clock_in']);
          todayRecordId.value = "mysql_active";
        } else {
          isCheckedIn.value = false;
        }
      }
    } catch (e) { debugPrint("Status Error: $e"); }
  }

  Future<void> markAttendanceInMySQL(Position position) async {
    String formattedTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        body: jsonEncode({
          "action": "check_in",
          "firebase_uid": AppSession.userId,
          "clock_in": formattedTime,
          "lat": position.latitude,
          "lng": position.longitude,
        }),
      );
      if (response.statusCode == 200) {
        refreshData();
      }
    } catch (e) { debugPrint("Check-in Error: $e"); }
  }

  Future<void> updateAttendanceInMySQL(Position position) async {
    DateTime now = DateTime.now();
    try {
      final statusRes = await http.post(Uri.parse(apiUrl),
          body: jsonEncode({"action": "get_status", "firebase_uid": AppSession.userId}));

      if (statusRes.statusCode == 200) {
        var statusData = jsonDecode(statusRes.body);
        if (statusData['status'] == "success") {
          DateTime dbIn = DateTime.parse(statusData['clock_in']);
          Duration diff = now.difference(dbIn);

          String formattedHours = "${diff.inHours.toString().padLeft(2, '0')}:${(diff.inMinutes % 60).toString().padLeft(2, '0')}:${(diff.inSeconds % 60).toString().padLeft(2, '0')}";

          await http.post(Uri.parse(apiUrl), body: jsonEncode({
            "action": "check_out",
            "firebase_uid": AppSession.userId,
            "clock_out": DateFormat('yyyy-MM-dd HH:mm:ss').format(now),
            "total_hours": formattedHours,
          }));
          refreshData();
        }
      }
    } catch (e) { debugPrint("Check-out Error: $e"); }
  }

  Future<void> fetchAttendanceFromMySQL() async {
    try {
      isLoading.value = true;
      final response = await http.post(
        Uri.parse(apiUrl),
        body: jsonEncode({"action": "fetch_history", "firebase_uid": AppSession.userId}),
      );
      if (response.statusCode == 200) {
        var res = jsonDecode(response.body);
        if (res['status'] == "success") {
          attendanceList.assignAll(List<Map<String, dynamic>>.from(res['data']));
        }
      }
    } catch (e) { debugPrint("Fetch History Error: $e"); }
    finally { isLoading.value = false; }
  }

  // Missing method fix for AttendanceDetailScreen
  void toggleTimeMode(bool value) {
    // Logic for auto/manual time if needed
  }
}