import 'dart:async';
import 'package:get/get.dart';
import '../screen/screen.dart';
import '../utils/app_session.dart';
import '../utils/shared_preferences_helper.dart';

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
    AppSession.restoreFromPrefs();
    bool isLogin = await sharedPreferencesHelper.retrievePrefBoolData('isLogin');

    if (isLogin && AppSession.isLoggedIn) {
      // Jo login hoy to direct Home Screen (General Dashboard)
      Get.offAllNamed(HomeScreen.pageId);
    } else {
      AppSession.clearMemory();
      await sharedPreferencesHelper.storeBoolPrefData('isLogin', false);
      Get.offAllNamed(LoginScreen.pageId);
    }
  }

  void restartAnimation() {
    isZoomingIn.value = !isZoomingIn.value;
  opacity.value = isZoomingIn.value ? 1.0 : 0.5;
    update();
  }

}