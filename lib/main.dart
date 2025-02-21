import 'package:connect_now/routs.dart';
import 'package:connect_now/screen/attendance_screen.dart';
import 'package:connect_now/screen/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get_navigation/src/root/get_material_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Flutter Demo',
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


