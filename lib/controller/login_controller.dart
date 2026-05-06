import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';

import '../screen/screen.dart';
import '../service/laravel_auth_service.dart';
import '../service/laravel_client_api_service.dart';
import '../utils/app_session.dart';
import '../utils/shared_preferences_helper.dart';

class LoginController extends GetxController {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  var isLoading = false.obs;
  var isPasswordVisible = false.obs;

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  void _showSnack(
    String title,
    String message, {
    Color backgroundColor = Colors.red,
    Color colorText = Colors.white,
    Duration duration = const Duration(seconds: 3),
  }) {
    final body = title.isEmpty ? message : '$title\n$message';
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final ctx = Get.context ?? Get.key.currentContext;
      if (ctx == null) {
        debugPrint(body);
        return;
      }
      final messenger = ScaffoldMessenger.maybeOf(ctx);
      if (messenger != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(body, style: TextStyle(color: colorText)),
            backgroundColor: backgroundColor,
            duration: duration,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        debugPrint(body);
      }
    });
  }

  Future<void> login() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      _showSnack('Error', 'Please fill all fields');
      return;
    }

    try {
      isLoading.value = true;
      final email = emailController.text.trim();
      final password = passwordController.text.trim();

      final result = await LaravelAuthService.login(
        email: email,
        password: password,
      );
      await sharedPreferencesHelper.storePrefData(kPrefApiAuthToken, result.token);
      await AppSession.persist(
        userId: result.userId,
        email: result.email,
        name: result.name,
      );
      if (result.loginUserMap != null) {
        await AppSession.mergeFromApiUserMap(result.loginUserMap!);
      }
      try {
        final apiUser = await LaravelClientApiService.fetchCurrentUser();
        await AppSession.mergeFromApiUserMap(apiUser);
      } catch (_) {
        // Profile still comes from login response if /client/user fails
      }
      await sharedPreferencesHelper.storeBoolPrefData('isLogin', true);

      Get.offAllNamed(AttendanceScreen.pageId);
    } on LaravelAuthException catch (e) {
      await sharedPreferencesHelper.clearPrefDataByKey(kPrefApiAuthToken);
      AppSession.clearMemory();
      _showSnack('Login Failed', e.message);
    } catch (e) {
      await sharedPreferencesHelper.clearPrefDataByKey(kPrefApiAuthToken);
      AppSession.clearMemory();
      _showSnack('Login Failed', e.toString());
    } finally {
      isLoading.value = false;
    }
  }
}
