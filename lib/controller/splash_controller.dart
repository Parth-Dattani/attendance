import 'dart:async';
import 'package:get/get.dart';
import '../screen/screen.dart';
import '../utils/app_session.dart';
import '../utils/shared_preferences_helper.dart';

class SplashController extends GetxController {
  var opacity = 0.0.obs;
  var offset = 30.0.obs;
  var scale = 0.8.obs;

  @override
  void onInit() {
    super.onInit();
    startAnimations();
    checkLogin();
  }

  // એનિમેશન શરૂ કરવા માટે
  void startAnimations() {
    Future.delayed(const Duration(milliseconds: 500), () {
      opacity.value = 1.0;
      offset.value = 0.0;
      scale.value = 1.0;
    });
  }

  // લોગિન ચેક અને નેવિગેશન
  void checkLogin() async {
    // ૧. પહેલા Prefs માંથી ડેટા રિસ્ટોર કરો
    await sharedPreferencesHelper.getSharedPreferencesInstance();
    AppSession.restoreFromPrefs();

    bool isLogin = await sharedPreferencesHelper.retrievePrefBoolData('isLogin');

    // ૨. ૩ સેકન્ડનો વેઈટ આપો જેથી એનિમેશન પૂરું થાય
    Timer(const Duration(seconds: 3), () async {
      if (isLogin && AppSession.isLoggedIn) {
        // જો લોગિન હોય તો સીધું હોમ સ્ક્રીન પર
        Get.offAllNamed(HomeScreen.pageId);
      } else {
        // નહીંતર ડેટા ક્લિયર કરીને લોગિન પર
        AppSession.clearMemory();
        await sharedPreferencesHelper.storeBoolPrefData('isLogin', false);
        Get.offAllNamed(LoginScreen.pageId);
      }
    });
  }

  // જો તમારે એનિમેશન લૂપમાં ચલાવવું હોય (Optional)
  void restartAnimation() {
    scale.value = scale.value == 1.0 ? 1.1 : 1.0;
  }
}