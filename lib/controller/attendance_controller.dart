import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../screen/screen.dart';
import '../service/laravel_client_api_service.dart';
import '../utils/app_session.dart';
import '../utils/shared_preferences_helper.dart';
import '../utils/user_role_utils.dart';

class AttendanceController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  var attendanceList = <Map<String, dynamic>>[].obs;
  var isLoading = true.obs;
  var userRole = 'user'.obs;
  /// Employees with role `user` (for admin "absent today" = team − present today).
  var teamUserCount = 0.obs;
  final DateFormat formatter = DateFormat('dd MMM yyyy hh:mm a');

  var officeLat = 0.0.obs;
  var officeLng = 0.0.obs;
  var officeRadius = 100.0.obs;

  var isAutoTime = true.obs;
  var selectedClockIn = DateTime.now().obs;
  var selectedClockOut = DateTime.now().obs;

  var isCheckedIn = false.obs;
  var isCheckedOut = false.obs;
  var todayRecordId = "".obs;

  @override
  void onInit() {
    super.onInit();
    fetchOfficeLocation();

    if (AppSession.isLoggedIn) {
      initialDataLoad();
    } else {
      isLoading.value = false;
    }
  }

  Future<void> fetchOfficeLocation() async {
    if (LaravelClientApiService.hasBearerToken) {
      return;
    }
    try {
      DocumentSnapshot doc =
          await _firestore.collection('settings').doc('office_location').get();
      if (doc.exists) {
        officeLat.value = doc.get('lat') ?? 0.0;
        officeLng.value = doc.get('lng') ?? 0.0;
        officeRadius.value = (doc.get('radius') ?? 100).toDouble();
        debugPrint(
            "Office Location Loaded: ${officeLat.value}, ${officeLng.value}");
      } else {
        debugPrint("Office location document not found in Firestore!");
      }
    } catch (e) {
      debugPrint("Error fetching office location: $e");
    }
  }

  int get monthlyPresentDays {
    DateTime now = DateTime.now();
    return attendanceList
        .where((record) =>
            DateTime.parse(record['clockInTime']).month == now.month)
        .map((record) => DateFormat('yyyy-MM-dd')
            .format(DateTime.parse(record['clockInTime'])))
        .toSet()
        .length;
  }

  String get monthlyTotalHours {
    int totalMinutes = 0;
    DateTime now = DateTime.now();

    var monthlyRecords = attendanceList
        .where(
          (record) =>
              DateTime.parse(record['clockInTime']).month == now.month &&
              record['totalHours'] != null,
        )
        .toList();

    for (var record in monthlyRecords) {
      List<String> parts = record['totalHours'].split(':');
      if (parts.length == 2) {
        totalMinutes += (int.parse(parts[0]) * 60) + int.parse(parts[1]);
      }
    }

    int hours = totalMinutes ~/ 60;
    int minutes = totalMinutes % 60;
    return "${hours}h ${minutes}m";
  }

  int get _sundaysTillNow {
    DateTime now = DateTime.now();
    int count = 0;
    for (int i = 1; i <= now.day; i++) {
      if (DateTime(now.year, now.month, i).weekday == DateTime.sunday) {
        count++;
      }
    }
    return count;
  }

  int get monthlyAbsentDays {
    DateTime now = DateTime.now();
    int workingDaysTillNow = now.day - _sundaysTillNow;
    int absent = workingDaysTillNow - monthlyPresentDays;
    return absent < 0 ? 0 : absent;
  }

  String get averageDailyHours {
    if (monthlyPresentDays == 0) return "0h 0m";

    int totalMinutes = 0;
    var monthlyRecords = attendanceList
        .where(
          (record) =>
              DateTime.parse(record['clockInTime']).month ==
                  DateTime.now().month &&
              record['totalHours'] != null,
        )
        .toList();

    for (var record in monthlyRecords) {
      List<String> parts = record['totalHours'].split(':');
      if (parts.length == 2) {
        totalMinutes += (int.parse(parts[0]) * 60) + int.parse(parts[1]);
      }
    }

    int avgMinutes = totalMinutes ~/ monthlyPresentDays;
    int h = avgMinutes ~/ 60;
    int m = avgMinutes % 60;

    return "${h}h ${m}m";
  }

  List<double> get weeklyData {
    List<double> last7Days = List.filled(7, 0.0);
    DateTime today = DateTime.now();

    for (int i = 0; i < 7; i++) {
      DateTime date = today.subtract(Duration(days: i));
      String dateStr = DateFormat('yyyy-MM-dd').format(date);

      var records = attendanceList
          .where((r) => r['clockInTime'].toString().contains(dateStr))
          .toList();

      int dailyMinutes = 0;
      for (var r in records) {
        if (r['totalHours'] != null) {
          List<String> p = r['totalHours'].split(':');
          dailyMinutes += (int.parse(p[0]) * 60) + int.parse(p[1]);
        }
      }
      last7Days[6 - i] = dailyMinutes / 60;
    }
    return last7Days;
  }

  /// Admin: how many **different people** have at least one clock-in **today**
  /// (by `uid`; if `uid` missing, each record counts so list vs card stay aligned).
  int get adminTodayDistinctPresent {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final keys = <String>{};
    for (final r in attendanceList) {
      try {
        final ci = r['clockInTime']?.toString() ?? '';
        if (!ci.contains(today)) continue;
        final u = r['uid']?.toString();
        if (u != null && u.isNotEmpty) {
          keys.add('u:$u');
        } else {
          keys.add('r:${r['id'] ?? ci}');
        }
      } catch (_) {}
    }
    return keys.length;
  }

  /// Admin: team members who did not check in today (needs [teamUserCount]).
  int get adminTodayAbsentCount {
    final total = teamUserCount.value;
    if (total <= 0) return 0;
    final absent = total - adminTodayDistinctPresent;
    return absent < 0 ? 0 : absent;
  }

  Future<void> fetchTeamUserCount() async {
    if (LaravelClientApiService.hasBearerToken) {
      try {
        final emps = await LaravelClientApiService.fetchEmployees();
        teamUserCount.value = emps.length;
      } catch (e) {
        debugPrint("fetchTeamUserCount (API): $e");
        teamUserCount.value = 0;
      }
      return;
    }
    try {
      final q = await _firestore
          .collection('users')
          .where('role', isEqualTo: 'user')
          .get();
      teamUserCount.value = q.docs.length;
    } catch (e) {
      debugPrint("fetchTeamUserCount: $e");
      teamUserCount.value = 0;
    }
  }

  Future<void> initialDataLoad() async {
    try {
      isLoading.value = true;
      final uid = AppSession.userId;
      if (uid == null || uid.isEmpty) {
        isLoading.value = false;
        return;
      }

      if (LaravelClientApiService.hasBearerToken) {
        final r = AppSession.cachedApiRole?.trim();
        userRole.value =
            (r != null && r.isNotEmpty) ? r : 'user';
        if (isAdminLikeRole(userRole.value)) {
          await fetchTeamUserCount();
        }
        attendanceList.clear();
        checkTodayStatus();
        isLoading.value = false;
        return;
      }

      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        userRole.value = userDoc.get('role') ?? 'user';
      } else {
        userRole.value = 'user';
      }
      final apiRole = AppSession.cachedApiRole;
      if (apiRole != null && apiRole.isNotEmpty) {
        userRole.value = apiRole;
      }

      if (isAdminLikeRole(userRole.value)) {
        await fetchTeamUserCount();
      }

      startAttendanceStream();
    } catch (e) {
      isLoading.value = false;
      debugPrint("Error loading initial data: $e");
    }
  }

  void startAttendanceStream() {
    if (LaravelClientApiService.hasBearerToken) {
      return;
    }
    final uid = AppSession.userId;
    if (uid == null || uid.isEmpty) return;

    Query query = _firestore.collection('attendance');
    if (!isAdminLikeRole(userRole.value)) {
      query = query.where('uid', isEqualTo: uid);
    }

    query.orderBy('timestamp', descending: true).snapshots().listen(
      (snapshot) {
        var tempList = snapshot.docs.map((doc) {
          var data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          return data;
        }).toList();

        attendanceList.assignAll(tempList);
        checkTodayStatus();
        isLoading.value = false;
      },
      onError: (error) {
        isLoading.value = false;
        debugPrint("Firestore Listener Error: $error");
      },
    );
  }

  void checkTodayStatus() {
    DateTime now = DateTime.now();
    String todayDate = DateFormat('yyyy-MM-dd').format(now);

    var todayRecords = attendanceList
        .where(
          (record) => record['clockInTime'].toString().contains(todayDate),
        )
        .toList();

    if (todayRecords.isNotEmpty) {
      var latestRecord = todayRecords.first;
      if (latestRecord['clockOutTime'] == null) {
        isCheckedIn.value = true;
        isCheckedOut.value = false;
        todayRecordId.value = latestRecord['id'] ?? "";
      } else {
        isCheckedIn.value = false;
        isCheckedOut.value = false;
        todayRecordId.value = "";
      }
    } else {
      isCheckedIn.value = false;
      isCheckedOut.value = false;
      todayRecordId.value = "";
    }
  }

  String get todayTotalHours {
    int totalMinutes = 0;
    DateTime now = DateTime.now();
    String todayDate = DateFormat('yyyy-MM-dd').format(now);

    var todayRecords = attendanceList
        .where(
          (record) =>
              record['clockInTime'].toString().contains(todayDate) &&
              record['totalHours'] != null,
        )
        .toList();

    for (var record in todayRecords) {
      List<String> parts = record['totalHours'].split(':');
      if (parts.length == 2) {
        totalMinutes += (int.parse(parts[0]) * 60) + int.parse(parts[1]);
      }
    }

    int hours = totalMinutes ~/ 60;
    int minutes = totalMinutes % 60;
    return "${hours.toString().padLeft(2, '0')}h ${minutes.toString().padLeft(2, '0')}m";
  }

  Future<bool> checkLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) return false;

    Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);

    double distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      officeLat.value,
      officeLng.value,
    );

    return distance <= officeRadius.value;
  }

  void toggleTimeMode(bool value) {
    isAutoTime.value = value;
    if (value) {
      selectedClockIn.value = DateTime.now();
      selectedClockOut.value = DateTime.now();
    }
  }

  Future<void> logout() async {
    await LaravelClientApiService.logoutRemote();
    AppSession.clearMemory();
    await sharedPreferencesHelper.clearPrefData();
    await sharedPreferencesHelper.clearPrefDataByKey('email');
    await sharedPreferencesHelper.clearPrefDataByKey('password');
    await sharedPreferencesHelper.storeBoolPrefData('isLogin', false);
    Get.offAllNamed(LoginScreen.pageId);
  }

  Future<void> deleteAttendance(String id) async {
    if (LaravelClientApiService.hasBearerToken) {
      Get.snackbar(
        'Attendance',
        'Records are managed on the server for API sign-in.',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }
    try {
      await _firestore.collection('attendance').doc(id).delete();
      Get.snackbar("Deleted", "Record removed successfully",
          backgroundColor: Colors.green, colorText: Colors.white);
    } catch (e) {
      Get.snackbar("Error", "Delete failed: $e",
          backgroundColor: Colors.red, colorText: Colors.white);
    }
  }
}
