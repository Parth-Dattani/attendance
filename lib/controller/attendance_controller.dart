
import 'package:connect_now/controller/base_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../database/db_helper.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../utils/shared_preferences_helper.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/shared_preferences_helper.dart'; // તમારો પાથ ચેક કરી લેજો

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/shared_preferences_helper.dart'; // તમારો પાથ ચેક કરી લેજો

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/shared_preferences_helper.dart';


import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/shared_preferences_helper.dart'; // તમારો પાથ ચેક કરી લેજો

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/shared_preferences_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/shared_preferences_helper.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';

class AttendanceController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // રિયલ-ટાઇમ ડેટા લિસ્ટ અને લોડિંગ સ્ટેટ
  var attendanceList = <Map<String, dynamic>>[].obs;
  var isLoading = true.obs;
  var userRole = 'user'.obs;
  final DateFormat formatter = DateFormat('dd MMM yyyy hh:mm a');

  // --- ડાયનેમિક ઓફિસ લોકેશન વેરીએબલ્સ ---
  var officeLat = 0.0.obs;
  var officeLng = 0.0.obs;
  var officeRadius = 100.0.obs; // ડિફોલ્ટ ૧૦૦ મીટર રેન્જ

  // સમય પસંદગી માટેના વેરીએબલ્સ
  var isAutoTime = true.obs;
  var selectedClockIn = DateTime.now().obs;
  var selectedClockOut = DateTime.now().obs;

  // હાજરીના સ્ટેટસ વેરીએબલ્સ
  var isCheckedIn = false.obs;
  var isCheckedOut = false.obs;
  var todayRecordId = "".obs;

  @override
  void onInit() {
    super.onInit();
    // ૧. પહેલા ઓફિસ લોકેશન ડેટાબેઝમાંથી લોડ કરો
    fetchOfficeLocation();

    // ૨. ઓથોરાઈઝેશન સ્ટેટ લિસનર
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        initialDataLoad();
      }
    });
  }

  // --- Firestore માંથી ઓફિસ લોકેશન ફેચ કરવું ---
  Future<void> fetchOfficeLocation() async {
    try {
      DocumentSnapshot doc = await _firestore.collection('settings').doc('office_location').get();
      if (doc.exists) {
        officeLat.value = doc.get('lat') ?? 0.0;
        officeLng.value = doc.get('lng') ?? 0.0;
        officeRadius.value = (doc.get('radius') ?? 100).toDouble();
        debugPrint("Office Location Loaded: ${officeLat.value}, ${officeLng.value}");
      } else {
        debugPrint("Office location document not found in Firestore!");
      }
    } catch (e) {
      debugPrint("Error fetching office location: $e");
    }
  }

  // ૧. મહિનાના કુલ પ્રેઝન્ટ દિવસો (Unique Days)
  int get monthlyPresentDays {
    DateTime now = DateTime.now();
    // જે દિવસોમાં ઓછામાં ઓછી એક એન્ટ્રી હોય તેવા યુનિક દિવસો ગણો
    return attendanceList
        .where((record) => DateTime.parse(record['clockInTime']).month == now.month)
        .map((record) => DateFormat('yyyy-MM-dd').format(DateTime.parse(record['clockInTime'])))
        .toSet()
        .length;
  }

// ૨. મહિનાના કુલ વર્કિંગ કલાકો (Total Monthly Hours)
  String get monthlyTotalHours {
    int totalMinutes = 0;
    DateTime now = DateTime.now();

    var monthlyRecords = attendanceList.where(
          (record) => DateTime.parse(record['clockInTime']).month == now.month && record['totalHours'] != null,
    ).toList();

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

  // 1. Chalu mahina ma aaj sudhi ma ketla Sunday gaya te ganva mate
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

// ૩. મહિનાના અંદાજિત એબસન્ટ દિવસો (Working days - Present days) (Sunday sivay na)
  int get monthlyAbsentDays {
    DateTime now = DateTime.now();

    // Total divas (aaj sudhi na) - Sundays - Present Days
    int workingDaysTillNow = now.day - _sundaysTillNow;
    int absent = workingDaysTillNow - monthlyPresentDays;

    return absent < 0 ? 0 : absent; // Jo extra kam karyu hoy to 0 batavshe
  }

  // મહિનાના સરેરાશ કામના કલાકો ગણવા માટે
  String get averageDailyHours {
    if (monthlyPresentDays == 0) return "0h 0m";

    // કુલ મિનિટ્સ કાઢો
    int totalMinutes = 0;
    var monthlyRecords = attendanceList.where(
          (record) => DateTime.parse(record['clockInTime']).month == DateTime.now().month && record['totalHours'] != null,
    ).toList();

    for (var record in monthlyRecords) {
      List<String> parts = record['totalHours'].split(':');
      if (parts.length == 2) {
        totalMinutes += (int.parse(parts[0]) * 60) + int.parse(parts[1]);
      }
    }

    // સરેરાશ મિનિટ્સ = કુલ મિનિટ્સ / હાજર દિવસો
    int avgMinutes = totalMinutes ~/ monthlyPresentDays;
    int h = avgMinutes ~/ 60;
    int m = avgMinutes % 60;

    return "${h}h ${m}m";
  }

  // છેલ્લા ૭ દિવસના કામના કલાકોનો ડેટા
  List<double> get weeklyData {
    List<double> last7Days = List.filled(7, 0.0);
    DateTime today = DateTime.now();

    for (int i = 0; i < 7; i++) {
      DateTime date = today.subtract(Duration(days: i));
      String dateStr = DateFormat('yyyy-MM-dd').format(date);

      var records = attendanceList.where((r) => r['clockInTime'].toString().contains(dateStr)).toList();

      int dailyMinutes = 0;
      for (var r in records) {
        if (r['totalHours'] != null) {
          List<String> p = r['totalHours'].split(':');
          dailyMinutes += (int.parse(p[0]) * 60) + int.parse(p[1]);
        }
      }
      // કલાકોમાં ફેરવો (દા.ત. ૮ કલાક ૩૦ મિનિટ = ૮.૫)
      last7Days[6 - i] = dailyMinutes / 60;
    }
    return last7Days;
  }

  // ૩. શરૂઆતનો ડેટા લોડ કરવો (રોલ અને અટેન્ડન્સ)
  Future<void> initialDataLoad() async {
    try {
      isLoading.value = true;
      String uid = FirebaseAuth.instance.currentUser!.uid;

      DocumentSnapshot userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        userRole.value = userDoc.get('role') ?? 'user';
      }

      startAttendanceStream();
    } catch (e) {
      isLoading.value = false;
      debugPrint("Error loading initial data: $e");
    }
  }

  // ૪. Firestore માંથી રિયલ-ટાઇમ ડેટા મેળવવો
  void startAttendanceStream() {
    String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    Query query = _firestore.collection('attendance');
    if (userRole.value != 'admin') {
      query = query.where('uid', isEqualTo: uid);
    }

    query.orderBy('timestamp', descending: true)
        .snapshots()
        .listen((snapshot) {
      var tempList = snapshot.docs.map((doc) {
        var data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      attendanceList.assignAll(tempList);
      checkTodayStatus();
      isLoading.value = false;
    }, onError: (error) {
      isLoading.value = false;
      debugPrint("Firestore Listener Error: $error");
    });
  }

  // ૫. આજનું સ્ટેટસ ચેક કરવું (Multiple Entry Logic)
  void checkTodayStatus() {
    DateTime now = DateTime.now();
    String todayDate = DateFormat('yyyy-MM-dd').format(now);

    var todayRecords = attendanceList.where(
          (record) => record['clockInTime'].toString().contains(todayDate),
    ).toList();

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

  // ૬. ડેશબોર્ડ માટે આજના કુલ કલાકો ગણવા
  String get todayTotalHours {
    int totalMinutes = 0;
    DateTime now = DateTime.now();
    String todayDate = DateFormat('yyyy-MM-dd').format(now);

    var todayRecords = attendanceList.where(
          (record) => record['clockInTime'].toString().contains(todayDate) && record['totalHours'] != null,
    ).toList();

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

  // ૭. લોકેશન વેરિફિકેશન (હવે ડાયનેમિક વેલ્યુ વાપરશે)
  Future<bool> checkLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) return false;

    Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);

    // ડાયનેમિક વેલ્યુનો ઉપયોગ
    double distance = Geolocator.distanceBetween(
        position.latitude, position.longitude,
        officeLat.value, officeLng.value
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
    await FirebaseAuth.instance.signOut();
    Get.offAllNamed('/LoginScreen');
  }

  Future<void> deleteAttendance(String id) async {
    try {
      await _firestore.collection('attendance').doc(id).delete();
      Get.snackbar("Deleted", "Record removed successfully", backgroundColor: Colors.green, colorText: Colors.white);
    } catch (e) {
      Get.snackbar("Error", "Delete failed: $e", backgroundColor: Colors.red, colorText: Colors.white);
    }
  }
}