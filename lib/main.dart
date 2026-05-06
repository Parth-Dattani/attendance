import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/routs.dart';
import 'package:connect_now/screen/screen.dart';
import 'package:connect_now/service/laravel_client_api_service.dart';
import 'package:connect_now/utils/app_session.dart';
import 'package:connect_now/utils/shared_preferences_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';

import 'firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: 'assets/env/app.env');
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await sharedPreferencesHelper.getSharedPreferencesInstance();
  AppSession.restoreFromPrefs();

  LaravelClientApiService.onUnauthorized = () async {
    AppSession.clearMemory();
    await sharedPreferencesHelper.clearPrefData();
    await sharedPreferencesHelper.storeBoolPrefData('isLogin', false);
    await Future<void>.delayed(Duration.zero);
    Get.offAllNamed(LoginScreen.pageId);
  };

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Attendance App',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: ColorsConfig.appColor,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        appBarTheme: AppBarTheme(
          backgroundColor: ColorsConfig.appColor,
          foregroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          foregroundColor: Colors.white,
        ),
      ),
      initialRoute: SplashScreen.pageId,
      getPages: appPages,
      debugShowCheckedModeBanner: false,
    );
  }
}
