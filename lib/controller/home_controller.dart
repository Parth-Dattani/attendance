import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

import '../screen/screen.dart';
import '../service/laravel_client_api_service.dart';
import '../utils/utils.dart';

class HomeController extends GetxController {
  final isLoading = false.obs;
  final displayName = ''.obs;
  final userEmail = ''.obs;
  final userRole = 'user'.obs;

  @override
  void onInit() {
    super.onInit();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = AppSession.userId;
    if (uid == null || uid.isEmpty) return;
    userEmail.value = AppSession.userEmail ?? '';
    displayName.value = AppSession.userName ?? '';

    try {
      final apiUser = await LaravelClientApiService.fetchCurrentUser();
      await AppSession.mergeFromApiUserMap(apiUser);
      userEmail.value = AppSession.userEmail ?? '';
      displayName.value = AppSession.userName ?? '';
    } catch (_) {}

    if (!LaravelClientApiService.hasBearerToken) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(AppSession.userId ?? uid)
            .get();
        if (doc.exists) {
          if (displayName.value.isEmpty) {
            displayName.value = doc.get('name')?.toString() ?? '';
          }
          if (userEmail.value.isEmpty) {
            userEmail.value = doc.get('email')?.toString() ?? '';
          }
          var role = doc.get('role')?.toString() ?? 'user';
          if (AppSession.cachedApiRole != null &&
              AppSession.cachedApiRole!.isNotEmpty) {
            role = AppSession.cachedApiRole!;
          }
          userRole.value = role;
        } else if (AppSession.cachedApiRole != null &&
            AppSession.cachedApiRole!.isNotEmpty) {
          userRole.value = AppSession.cachedApiRole!;
        }
      } catch (_) {}
    } else if (AppSession.cachedApiRole != null &&
        AppSession.cachedApiRole!.isNotEmpty) {
      userRole.value = AppSession.cachedApiRole!;
    }
  }

  Future<void> logout() async {
    isLoading.value = true;
    try {
      await LaravelClientApiService.logoutRemote();
      AppSession.clearMemory();
      await sharedPreferencesHelper.clearPrefData();
      await sharedPreferencesHelper.clearPrefDataByKey('email');
      await sharedPreferencesHelper.clearPrefDataByKey('password');
      await sharedPreferencesHelper.clearPrefDataByKey('isLogin');
      Get.offAllNamed(LoginScreen.pageId);
    } finally {
      isLoading.value = false;
    }
  }
}
