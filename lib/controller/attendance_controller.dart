
import 'package:connect_now/controller/base_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../database/db_helper.dart';

class AttendanceController extends BaseController {
  var attendanceList = <Map<String, dynamic>>[].obs;
  final DateFormat formatter = DateFormat('dd MMM yyyy hh:mm a');

  var isAbsent = false.obs;
  var isLate = false.obs;
  var isEarlyClockOut = false.obs;
  var clockInTime = Rxn<DateTime>();
  var clockOutTime = Rxn<DateTime>();
  var nameController = TextEditingController();
  var remarkController = TextEditingController();
  final _formKey = GlobalKey<FormState>();


  @override
  void onInit() {
    super.onInit();
    fetchAttendance();
  }

  Future<void> fetchAttendance() async {
    isLoading.value = true;
    final records = await AttendanceDatabase.instance.fetchAttendance();
    attendanceList.assignAll(records);
    isLoading.value = false;
  }

  Future<void> addOrUpdateAttendance(Map<String, dynamic> data) async {
    await AttendanceDatabase.instance.addOrUpdateAttendance(data);
    fetchAttendance();
  }

  Future<void> deleteAttendance(String id) async {
    await AttendanceDatabase.instance.deleteAttendance(id);
    fetchAttendance();
  }

  void deleteAttendanceLocally(String recordId) {
    attendanceList.removeWhere((record) => record['id'] == recordId);
  }

  static String formatTime(String? time) {
    if (time == null || time.isEmpty) return "Not Set";
    try {
      DateFormat inputFormat = time.length > 5 ? DateFormat("HH:mm:ss") : DateFormat("HH:mm");
      DateFormat outputFormat = DateFormat("hh:mm a");
      DateTime parsedTime = inputFormat.parse(time);
      return outputFormat.format(parsedTime);
    } catch (e) {
      print("Error parsing time: $e");
      return "Invalid Time";
    }
  }

}


///Code Work
// class AttendanceController extends GetxController {
//   var attendanceList = <Map<String, dynamic>>[].obs;
//   late Database _db;
//
//   @override
//   void onInit() {
//     super.onInit();
//     _initDB();
//   ///fetchAttendanceRecords();
//   }
//
//   void fetchAttendanceRecords() {
//     attendanceList.assignAll([
//       {
//         'id': 1,
//         'name': 'John Doe',
//         'clockInTime': '08:30',
//         'clockOutTime': '17:00',
//       },
//       {
//         'id': 2,
//         'name': 'Jane Smith',
//         'clockInTime': '09:15',
//         'clockOutTime': '18:30',
//       },
//       {
//         'id': 3,
//         'name': 'Michael Johnson',
//         'clockInTime': '10:00',
//         'clockOutTime': '19:00',
//       },
//     ]);
//   }
//
//
//
//   Future<void> _initDB() async {
//     String path = join(await getDatabasesPath(), 'attendance.db');
//     _db = await openDatabase(
//       path,
//       version: 1,
//       onCreate: (db, version) async {
//         await db.execute('''
//           CREATE TABLE attendance (
//             id TEXT PRIMARY KEY,
//             name TEXT,
//             clockInTime TEXT,
//             clockOutTime TEXT,
//             isLate INTEGER,
//             isEarlyClockOut INTEGER,
//             isAbsent INTEGER DEFAULT 0,
//             absentRemark TEXT
//           )
//         ''');
//       },
//     );
//     fetchAttendance();
//   }
//
//   Future<void> fetchAttendance() async {
//     final List<Map<String, dynamic>> records = await _db.query('attendance');
//     attendanceList.assignAll(records);
//   }
//   /// Fetch records and convert DateTime fields
//   // Future<void> fetchAttendance() async {
//   //   final List<Map<String, dynamic>> records = await _db.query('attendance');
//   //
//   //   // Convert DateTime string to DateTime object
//   //   attendanceList.assignAll(records.map((record) {
//   //     return {
//   //       'id': record['id'],
//   //       'name': record['name'],
//   //       'clockInTime': record['clockInTime'] != null
//   //           ? DateTime.parse(record['clockInTime'])
//   //           : null,
//   //       'clockOutTime': record['clockOutTime'] != null
//   //           ? DateTime.parse(record['clockOutTime'])
//   //           : null,
//   //       'isLate': record['isLate'],
//   //       'isEarlyClockOut': record['isEarlyClockOut'],
//   //       'absentRemark': record['absentRemark'],
//   //     };
//   //   }).toList());
//   // }
//
//   Future<void> addOrUpdateAttendance(Map<String, dynamic> data) async {
//     await _db.insert('attendance', data, conflictAlgorithm: ConflictAlgorithm.replace);
//     fetchAttendance();
//   }
//
//   /// Add or update attendance record
//   // Future<void> addOrUpdateAttendance(Map<String, dynamic> data) async {
//   //   await _db.insert(
//   //     'attendance',
//   //     {
//   //       'id': data['id'],
//   //       'name': data['name'],
//   //       'clockInTime': (data['clockInTime'] as DateTime?)?.toIso8601String(),
//   //       'clockOutTime': (data['clockOutTime'] as DateTime?)?.toIso8601String(),
//   //       'isLate': data['isLate'],
//   //       'isEarlyClockOut': data['isEarlyClockOut'],
//   //       'absentRemark': data['absentRemark'],
//   //     },
//   //     conflictAlgorithm: ConflictAlgorithm.replace,
//   //   );
//   //   fetchAttendance();
//   // }
//
//   Future<void> deleteAttendance(String id) async {
//     print("Idddd Delterf:---------${id}");
//     await _db.delete('attendance', where: 'id = ?', whereArgs: [id]);
//     fetchAttendance();
//   }
//
//   void deleteAttendance2(String recordId) {
//     attendanceList.removeWhere((record) => record['id'] == recordId);
//   }
//
// }

////code Work

// import 'package:get/get.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'dart:convert';
// import '../model/user_model.dart';
//
// class AttendanceController extends GetxController {
//   var attendanceList = <UserAttendance>[].obs;
//
//   @override
//   void onInit() {
//     super.onInit();
//     loadAttendance();
//   }
//
//   Future<void> loadAttendance() async {
//     final prefs = await SharedPreferences.getInstance();
//     List<String>? storedData = prefs.getStringList('attendanceList');
//
//     if (storedData != null) {
//       attendanceList.value =
//           storedData.map((e) => UserAttendance.fromJson(json.decode(e))).toList();
//     }
//   }
//
//   Future<void> saveAttendance() async {
//     final prefs = await SharedPreferences.getInstance();
//     List<String> data =
//     attendanceList.map((e) => json.encode(e.toJson())).toList();
//     await prefs.setStringList('attendanceList', data);
//   }
//
//   void addClockIn(String userId) {
//     var attendance = UserAttendance(userId: userId, clockIn: DateTime.now());
//     attendanceList.add(attendance);
//     saveAttendance();
//   }
//
//   void updateClockIn(String userId, DateTime newTime) {
//     int index = attendanceList.indexWhere((a) => a.userId == userId);
//     if (index != -1) {
//       attendanceList[index].clockIn = newTime;
//       attendanceList[index].isLate = newTime.hour >= 9;
//       attendanceList.refresh();
//       saveAttendance();
//     }
//   }
//
//   void addClockOut(String userId) {
//     int index = attendanceList.indexWhere((a) => a.userId == userId);
//     if (index != -1) {
//       attendanceList[index].clockOut = DateTime.now();
//       attendanceList[index].isEarly = attendanceList[index].clockOut!.hour < 17;
//       attendanceList.refresh();
//       saveAttendance();
//     }
//   }
//
//   void updateClockOut(String userId, DateTime newTime) {
//     int index = attendanceList.indexWhere((a) => a.userId == userId);
//     if (index != -1) {
//       attendanceList[index].clockOut = newTime;
//       attendanceList.refresh();
//       saveAttendance();
//     }
//   }
//
//   void markAbsent(String userId, String remark) {
//     var attendance = UserAttendance(userId: userId, remark: remark);
//     attendanceList.add(attendance);
//     saveAttendance();
//   }
//
//   void deleteRecord(String userId) {
//     attendanceList.removeWhere((a) => a.userId == userId);
//     saveAttendance();
//   }
// }


///
// void addOrUpdateAttendance(Map<String, dynamic> record) {
//   int index = attendanceList.indexWhere((rec) => rec['id'] == record['id']);
//   if (index != -1) {
//     attendanceList[index] = record;
//   } else {
//     attendanceList.add(record);
//   }
//   attendanceList.refresh(); // Ensure UI updates
// }