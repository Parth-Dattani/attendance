import 'package:connect_now/controller/controller.dart';
import 'package:connect_now/controller/attendance_controller.dart';
import 'package:get/get.dart';

class HomeBinding extends Bindings{

  @override
  void dependencies() {
    Get.put<HomeController>(HomeController(),permanent:  false);
    Get.put<AttendanceController>(AttendanceController(), permanent: false);
  }

}