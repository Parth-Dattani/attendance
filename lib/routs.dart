import 'package:connect_now/binding/binding.dart';
import 'package:connect_now/screen/screen.dart';
import 'package:get/get.dart';

final List<GetPage> appPages = [

  GetPage(
      name: SplashScreen.pageId,
      page: ()=> SplashScreen(),
      binding: SplashBinding()
  ),

  GetPage(
      name: HomeScreen.pageId,
      page: ()=> HomeScreen(),
      binding: HomeBinding()
  ),

  GetPage(
      name: LoginScreen.pageId,
      page: ()=> LoginScreen(),
      binding: LoginBinding()
  ),

  GetPage(
      name: RegisterScreen.pageId,
      page: ()=> RegisterScreen(),
      binding: RegisterBinding()
  ),

  GetPage(
      name: SplashScreen.pageId,
      page: ()=> SplashScreen(),
      binding: SplashBinding()
  ),

  GetPage(
      name: AttendanceScreen.pageId,
      page: () => AttendanceScreen(),
      binding: AttendanceBinding()
  ),
];