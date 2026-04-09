import 'package:connect_now/routs.dart';
import 'package:connect_now/screen/attendance_screen.dart';
import 'package:connect_now/screen/splash_screen.dart';
import 'package:connect_now/utils/shared_preferences_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get_navigation/src/root/get_material_app.dart';
import 'firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';

void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await sharedPreferencesHelper.getSharedPreferencesInstance();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Attendance App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
     initialRoute: SplashScreen.pageId,
      getPages: appPages,
      //home: AttendanceListScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}


