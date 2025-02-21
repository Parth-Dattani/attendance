import '../utils/utils.dart';
import 'controller.dart';

class HomeController extends BaseController{

  Future<void> logout() async {
    isLoading.value = true;

    await sharedPreferencesHelper.clearPrefData();
    await sharedPreferencesHelper.clearPrefDataByKey('email');
    await sharedPreferencesHelper.clearPrefDataByKey('password');
    await sharedPreferencesHelper.clearPrefDataByKey('isLogin');

    ////Get.offAllNamed(LoginScreen.pageId);

    isLoading.value = false;
  }

}