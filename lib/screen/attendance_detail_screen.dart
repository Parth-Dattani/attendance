import 'package:connect_now/utils/validator.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../constant/color_config.dart';
import '../constant/text_style.dart';
import '../controller/attendance_controller.dart';
import 'package:intl/intl.dart';

class AttendanceDetailScreen extends StatefulWidget {
  final String? recordId;

  AttendanceDetailScreen({this.recordId});

  @override
  _AttendanceDetailScreenState createState() => _AttendanceDetailScreenState();
}

class _AttendanceDetailScreenState extends State<AttendanceDetailScreen> {
  final AttendanceController controller = Get.find();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController remarkController = TextEditingController();
  DateTime? clockInTime;
  DateTime? clockOutTime;
  bool isLate = false;
  bool isEarlyClockOut = false;
  final _formKey = GlobalKey<FormState>();
  bool isAbsent = false;

  @override
  void initState() {
    super.initState();
    if (widget.recordId != null) {
      loadRecord();
    }
  }

  void loadRecord() {
    final record = controller.attendanceList.firstWhere(
          (rec) => rec['id'] == widget.recordId,
      orElse: () => {},
    );
    if (record.isNotEmpty) {
      setState(() {
        nameController.text = record['name'];
        clockInTime = record['clockInTime'] != null ? DateTime.parse(record['clockInTime']) : null;
        clockOutTime = record['clockOutTime'] != null ? DateTime.parse(record['clockOutTime']) : null;
        isLate = record['isLate'] == 1;
        isEarlyClockOut = record['isEarlyClockOut'] == 1;
        isAbsent = record['isAbsent'] == 1;
        remarkController.text = record['absentRemark'] ?? '';
      });
    }
  }

  Future<void> pickDateTime(bool isClockIn) async {
    DateTime now = DateTime.now();
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );

    if (pickedDate != null) {
      TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(now),
      );

      if (pickedTime != null) {
        DateTime finalDateTime = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );

        setState(() {
          if (isClockIn) {
            clockInTime = finalDateTime;

            isLate = clockInTime!.hour > 9 || (clockInTime!.hour == 9 && clockInTime!.minute > 0);
          }
          else {
            clockOutTime = finalDateTime;
            isEarlyClockOut = clockOutTime!.hour < 18;
          }
        });
      }
    }
  }

  void saveRecord() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!isAbsent) {
      if (clockInTime == null) {
        Get.snackbar(
          "Error",
          "Please set Clock-in  time before saving.",
          backgroundColor: ColorsConfig.errorColor,
          colorText: Colors.white, // Text color
          icon: Icon(Icons.error, color: Colors.white),
          snackPosition: SnackPosition.BOTTOM,
          borderRadius: 8,
          margin: EdgeInsets.all(16),
          duration: Duration(seconds: 3),
          isDismissible: true,
          forwardAnimationCurve: Curves.easeOutBack,
          reverseAnimationCurve: Curves.easeInBack,
          barBlur: 10, // Slight blur effect
        );
        return;
      }

      if (clockOutTime == null) {
        Get.snackbar(
          "Error",
          "Please set Clock-out time before saving.",
          backgroundColor: ColorsConfig.errorColor,
          colorText: Colors.white, // Text color
          icon: Icon(Icons.error, color: Colors.white),
          snackPosition: SnackPosition.BOTTOM,
          borderRadius: 8,
          margin: EdgeInsets.all(16),
          duration: Duration(seconds: 3),
          isDismissible: true,
          forwardAnimationCurve: Curves.easeOutBack,
          reverseAnimationCurve: Curves.easeInBack,
          barBlur: 10,
        );
        return;
      }

      if (clockOutTime!.isBefore(clockInTime!)) {
        Get.snackbar(
          "Error",
          "Clock-out time must be after Clock-in time.",
          backgroundColor: ColorsConfig.errorColor,
          colorText: Colors.white, // Text color
          icon: Icon(Icons.error, color: Colors.white),
          snackPosition: SnackPosition.BOTTOM,
          borderRadius: 8,
          margin: EdgeInsets.all(16),
          duration: Duration(seconds: 3),
          isDismissible: true,
          forwardAnimationCurve: Curves.easeOutBack,
          reverseAnimationCurve: Curves.easeInBack,
          barBlur: 10,
        );
        return;
      }
    }

    final record = {
      'id': widget.recordId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      'name': nameController.text.trim(),
      'clockInTime': clockInTime?.toIso8601String(),
      'clockOutTime': clockOutTime?.toIso8601String(),
      'isLate': isLate ? 1 : 0,
      'isEarlyClockOut': isEarlyClockOut ? 1 : 0,
      'isAbsent': isAbsent ? 1 : 0,
      'absentRemark': isAbsent ? remarkController.text.trim() : '',
    };

    await controller.addOrUpdateAttendance(record);
    Get.back();
  }

  String formatDateTime(DateTime? dateTime) {
    return dateTime != null ? DateFormat('dd MMM yyyy, hh:mm a').format(dateTime) : 'Not Set';
  }

  @override
  Widget build(BuildContext context) {
    print("---=====----- RecordId:----${widget.recordId}");
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
          backgroundColor: ColorsConfig.appColor,
          title: Text(widget.recordId == null ? 'New Attendance' : 'Edit Attendance', style: CustomTextStyle.appBarText),
      leading: IconButton(onPressed: (){
        Get.back();
      }, icon: Icon(Icons.arrow_back_ios, color: ColorsConfig.whiteColor,)),
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // User Name Field
              TextFormField(
                controller: nameController,
                decoration: InputDecoration(labelText: 'User Name', border: OutlineInputBorder()),
                validator: Validator.isName,
              //   validator: (value) =>
              //   value!.trim().isEmpty ?
              //   'User name cannot be empty' : null,
              ),
              SizedBox(height: 20),

              CheckboxListTile(
                title: Text('Mark as Absent'),
                value: isAbsent,
                onChanged: (val) {
                  setState(() {
                    isAbsent = val!;
                    if (isAbsent) {
                      clockInTime = null;
                      clockOutTime = null;
                      isLate = false;
                      isEarlyClockOut = false;
                    }
                  });
                },
              ),

              if (!isAbsent) ...[
                ListTile(
                  leading: Icon(Icons.access_time, color: Colors.blue),
                  title: Text('Clock-in: ${formatDateTime(clockInTime)}'),
                  trailing: ElevatedButton(
                    onPressed: () => pickDateTime(true),
                    child: Text('Set Time'),
                  ),
                ),

                ListTile(
                  leading: Icon(Icons.access_time, color: Colors.red),
                  title: Text('Clock-out: ${formatDateTime(clockOutTime)}'),
                  trailing: ElevatedButton(
                    onPressed: () => pickDateTime(false),
                    child: Text('Set Time'),
                  ),
                ),

                SizedBox(height: 10),

                if (clockInTime != null && clockOutTime != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5.0),
                    child: Text(
                      clockOutTime!.isBefore(clockInTime!)
                          ? '⚠️ Clock-out must be after clock-in!'
                          : '',
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                  ),

                // Late Checkbox
                CheckboxListTile(
                  title: Text('Mark as Late'),
                  value: isLate,
                  onChanged: (val) => setState(() => isLate = val!),
                ),

                CheckboxListTile(
                  title: Text('Early Clock-out'),
                  value: isEarlyClockOut,
                  onChanged: (val) => setState(() => isEarlyClockOut = val!),
                ),
              ],

              if (isAbsent)
                TextFormField(
                  controller: remarkController,
                  decoration: InputDecoration(labelText: 'Absent Remark', border: OutlineInputBorder()),
                  maxLines: 2,
                  validator: (value) {
                    if (isAbsent && value!.trim().isEmpty) {
                      return 'Remark is required if absent';
                    }
                    return null;
                  },
                ),

              SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: Icon(Icons.save),
                  label: Text('Save Attendance'),
                  onPressed: saveRecord,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

