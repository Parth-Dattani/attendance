import 'dart:async';
import 'dart:math';
import 'package:get/get.dart';
import '../screen/screen.dart';
import '../utils/shared_preferences_helper.dart';
import 'controller.dart';


class SplashController extends GetxController{
  var isZoomingIn = true.obs;
  var opacity = 0.0.obs;
  var offset = 20.0.obs;
  var rotationAngle = 0.0.obs;
  var flipAngle = 0.0.obs;

  @override
  void onInit() {
    Timer(Duration(milliseconds: 400), () {
      opacity.value = 1.0;
      offset.value = 0.0;
    });


    Timer(Duration(seconds: 2), checkLogin);
    super.onInit();
  }

  void checkLogin() async {
    // SharedPrefs mathi login status fetch karo
    bool isLogin = await sharedPreferencesHelper.retrievePrefBoolData('isLogin');

    if (isLogin) {
      // Jo login hoy to direct Attendance Screen
      Get.offAllNamed(AttendanceScreen.pageId);
    } else {
      // Jo login na hoy to Login Screen par jao
      Get.offAllNamed(LoginScreen.pageId);
    }
  }

  void restartAnimation() {
    isZoomingIn.value = !isZoomingIn.value;
  opacity.value = isZoomingIn.value ? 1.0 : 0.5;
    update();
  }

}