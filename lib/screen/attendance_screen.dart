import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/constant/text_style.dart';
import 'package:flutter/material.dart';

import '../controller/attendance_controller.dart';
import '../database/db_helper.dart';
import 'attendance_detail_screen.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'attendance_detail_screen.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/attendance_controller.dart';
import 'attendance_detail_screen.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';


class AttendanceScreen extends GetView<AttendanceController>{

  static const pageId = "/AttendanceScreen";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          backgroundColor: ColorsConfig.appColor,
          title: Text('User Attendance',
            style: CustomTextStyle.appBarText,)),
      body: Obx(() {
        if (controller.attendanceList.isEmpty && controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        } else if (controller.attendanceList.isEmpty) {
          return const Center(child: Text("No attendance records yet!"));
        }

        return ListView.separated(
          itemCount: controller.attendanceList.length,
          separatorBuilder: (context, index) => const Divider(),
          itemBuilder: (context, index) {
            final record = controller.attendanceList[index];
            return Card(
              elevation: 2,
              margin: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: record['clockInTime'] == null
                      ? ColorsConfig.errorColor
                      : ColorsConfig.greenColor3,
                  child: Icon(
                    record['clockInTime'] == null ? Icons.close : Icons.check,
                    color: ColorsConfig.whiteColor,
                  ),
                ),
                title: Text(record['name'].toString().capitalize!, style: CustomTextStyle.titleTextStyle,
                ),
                subtitle:
                record['isAbsent'] == 0 ?
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Clock In: ${record['clockInTime'] != null ?  controller.formatter.format(DateTime.parse(record['clockInTime'])) : 'Not Set'}", style: CustomTextStyle.subtitleText,
                    ),
                    Text(
                      "Clock Out: ${record['clockOutTime'] != null ? controller.formatter.format(DateTime.parse(record['clockOutTime'])) : 'Not Set'}",style: CustomTextStyle.subtitleText,
                    ),
                  ],
                ) : 
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Absent"),
                    Text(""),
                  ],
                ),
                trailing:
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        child: IconButton(
                          icon: Icon(Icons.edit, color: ColorsConfig.blueColor),
                          onPressed: () {
                            Get.to(() => AttendanceDetailScreen(
                                recordId: record['id']
                            ),
                                transition: Transition.fadeIn);
                          },
                        ),
                      ),
                      SizedBox(height: 15,),
                      Expanded(
                        child: IconButton(
                          icon: Icon(Icons.delete, color: ColorsConfig.errorColor),
                          onPressed: () {
                            print("Delete:- ID :: ${record['name']}");
                            _confirmDelete(context, record['id']);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                onTap: (){
                  showAttendanceDetailsDialog(context, record);
                },
              ),
            );
          },
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: ColorsConfig.blueBorderColor,
        label: Text("Add Attendance"),
        icon: Icon(Icons.add),
        onPressed: () {
          Get.to(() => AttendanceDetailScreen(), transition: Transition.zoom);
        },
      ),
    );
  }

  void showAttendanceDetailsDialog(BuildContext context, Map<String, dynamic> record) {
    print("Selected :- User :----${record}");
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        String? clockInTimeStr = record['clockInTime'];
        String? clockOutTimeStr = record['clockOutTime'];

        DateTime? clockInTime = clockInTimeStr != null ? DateTime.parse(clockInTimeStr) : null;
        DateTime? clockOutTime = clockOutTimeStr != null ? DateTime.parse(clockOutTimeStr) : null;

        DateTime now = DateTime.now();
        DateTime expectedCheckIn = DateTime(now.year, now.month, now.day, 9, 0);
        DateTime expectedCheckOut = DateTime(now.year, now.month, now.day, 18, 0);

        bool isLateClockIn = clockInTime != null && clockInTime.isAfter(expectedCheckIn);
        bool isEarlyClockOut = clockOutTime != null && clockOutTime.isBefore(expectedCheckOut);

        DateFormat timeFormat = DateFormat("hh:mm a");
        String formattedClockInTime = clockInTime != null ? timeFormat.format(clockInTime) : 'Not Set';
        String formattedClockOutTime = clockOutTime != null ? timeFormat.format(clockOutTime) : 'Not Set';

        return ScaleTransition(
          scale: animation,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            title: Text("Attendance Details", style: CustomTextStyle.titleTextStyle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.person_rounded, color: ColorsConfig.blueColor),
                    SizedBox(width: 5),
                    Text("Name: ${record['name']}", style: CustomTextStyle.subtitleText,),
                  ],
                ),
                SizedBox(height: 8),
                Visibility(
                  visible: record['isAbsent'] == 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.access_time, color: ColorsConfig.blueColor),
                          const SizedBox(width: 5),
                          Text("Clock-in: $formattedClockInTime", style: CustomTextStyle.subtitleText),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(
                            isLateClockIn ? Icons.warning : Icons.check_circle,
                            color: isLateClockIn ? ColorsConfig.errorColor : ColorsConfig.greenColor3,
                          ),
                          SizedBox(width: 5),
                          Text(
                            isLateClockIn ? "Late Check-in" : "On Time",
                            style: TextStyle(
                              color: isLateClockIn ? ColorsConfig.errorColor : ColorsConfig.greenColor3,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.access_time, color: ColorsConfig.blueColor),
                          SizedBox(width: 5),
                          Text("Clock-out: $formattedClockOutTime", style: CustomTextStyle.subtitleText),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(
                            isEarlyClockOut ? Icons.warning : Icons.check_circle,
                            color: isEarlyClockOut ? ColorsConfig.colorOrange : ColorsConfig.greenColor3,
                          ),
                          SizedBox(width: 5),
                          Text(
                            isEarlyClockOut ? "Early Check-out" : "Time Completed",
                            style: TextStyle(
                              color: isEarlyClockOut ? ColorsConfig.colorOrange : ColorsConfig.greenColor3,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                    ],
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      clockInTime != null ? Icons.check_box_outlined : Icons.cancel_sharp,
                      color: clockInTime != null ? ColorsConfig.greenColor3 : ColorsConfig.errorColor,
                    ),
                    SizedBox(width: 5),
                    Text("Status: ${clockInTime != null ? 'Present' : 'Absent'}", style: CustomTextStyle.subtitleText),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Close"),
              ),
            ],
          ),
        );

      },
    );
  }

  void _confirmDelete(BuildContext context, String recordId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Delete Attendance", style: CustomTextStyle.titleTextStyle,),
        content: const Text("Are you sure you want to delete this record?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel",  style: TextStyle(color: ColorsConfig.blackColor),),
          ),
          TextButton(
            onPressed: () {
              print("Idddd Delterf:-------ss--${recordId}");
              controller.deleteAttendance(recordId);
              Navigator.pop(context);
            },
            child: Text("Delete", style: TextStyle(color: ColorsConfig.errorColor)),
          ),
        ],
      ),
    );
  }

}