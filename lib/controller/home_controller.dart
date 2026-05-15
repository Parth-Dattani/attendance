import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../screen/screen.dart';
import '../utils/utils.dart';
import 'controller.dart';

class HomeController extends GetxController {
  final isLoading = false.obs;
  final displayName = ''.obs;
  final userEmail = ''.obs;
  final userRole = 'user'.obs;

  final attendanceController = Get.isRegistered<AttendanceController>()
      ? Get.find<AttendanceController>()
      : Get.put(AttendanceController());

  @override
  void onInit() {
    super.onInit();
    _loadProfile();
    _loadMySQLData();
  }

  Future<void> _loadMySQLData() async {
    if (AppSession.isLoggedIn) {
      // AttendanceController ની મેથડ્સ અહીંથી કોલ કરો
      await attendanceController.checkTodayStatusFromMySQL();
      await attendanceController.fetchAttendanceFromMySQL();
    }
  }

  Future<void> _loadProfile() async {
    final uid = AppSession.userId;
    if (uid == null || uid.isEmpty) return;

    userEmail.value = AppSession.userEmail ?? '';
    displayName.value = AppSession.userName ?? '';

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        displayName.value = data['name']?.toString() ?? displayName.value;
        userEmail.value = data['email']?.toString() ?? userEmail.value;
        userRole.value = data['role']?.toString() ?? 'user';

        // Sync back to session if changed
        if (displayName.value != AppSession.userName) {
           await AppSession.persist(userId: uid, email: userEmail.value, name: displayName.value);
        }
      }
    } catch (e) {
      print("Error loading profile: $e");
    }
  }

  Future<void> logout() async {
    isLoading.value = true;
    try {
      await FirebaseAuth.instance.signOut();
      AppSession.clearMemory();
      await sharedPreferencesHelper.clearPrefData();
      await sharedPreferencesHelper.clearPrefDataByKey('email');
      await sharedPreferencesHelper.clearPrefDataByKey('password');
      await sharedPreferencesHelper.clearPrefDataByKey('isLogin');
      Get.offAllNamed(LoginScreen.pageId);
    } catch (e) {
      print("Error during logout: $e");
    } finally {
      isLoading.value = false;
    }
  }
}
