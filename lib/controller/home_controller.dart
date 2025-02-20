import 'package:get/get.dart';

import '../screen/screen.dart';
import '../utils/utils.dart';
import 'controller.dart';

class HomeController extends BaseController{

  Future<void> logout() async {
    // Optional: Add a loading indicator
    isLoading.value = true;

    await sharedPreferencesHelper.clearPrefData();
    await sharedPreferencesHelper.clearPrefDataByKey('email');
    await sharedPreferencesHelper.clearPrefDataByKey('password');
    await sharedPreferencesHelper.clearPrefDataByKey('isLogin');

//tempClose
    ////Get.offAllNamed(LoginScreen.pageId);

    isLoading.value = false;
  }

}