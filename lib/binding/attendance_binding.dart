import 'package:connect_now/controller/attendance_controller.dart';
import 'package:connect_now/controller/controller.dart';
import 'package:get/get.dart';

class AttendanceBinding extends Bindings{

  @override
  void dependencies() {
    Get.put<AttendanceController>(AttendanceController(),permanent:  false);
  }

}