import 'dart:async';
import 'package:connect_now/controller/base_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../screen/screen.dart';
import '../utils/utils.dart';
class SplashController extends BaseController{

  @override
  void onInit() {
    Timer(Duration(seconds: 5), checkLogin);
    super.onInit();
  }

  void checkLogin() async {
    Get.offAndToNamed(HomeScreen.pageId);

    // debugPrint("hello ${await sharedPreferencesHelper.retrievePrefBoolData('isLogin')}");
    // switch (
    // await sharedPreferencesHelper.retrievePrefBoolData('isLogin')) {
    //   case true:
    //     return Get.offAndToNamed(HomeScreen.pageId);
    //   case false:
    //     return Get.offAndToNamed(HomeScreen.pageId);
    // }
  }

}