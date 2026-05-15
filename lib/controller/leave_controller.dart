import 'package:connect_now/model/leave_model.dart';
import 'package:connect_now/utils/app_session.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/laravel_api_config.dart';

class LeaveController extends GetxController {
  var isLoading = false.obs;
  var userLeaves = <LeaveModel>[].obs;

  final leaveTypes = ['Sick', 'Casual', 'PL', 'Maternity', 'Other'];
  var selectedType = 'Sick'.obs;
  var startDate = DateTime.now().obs;
  var endDate = DateTime.now().obs;
  final reasonController = TextEditingController();

  Future<bool> applyLeave() async {
    if (reasonController.text.isEmpty) {
      return false;
    }

    try {
      isLoading.value = true;
      final response = await http.post(
        Uri.parse("${LaravelApiConfig.normalizedBase}/leave.php?action=apply_leave"),
        body: {
          'firebase_uid': AppSession.userId,
          'leave_type': selectedType.value,
          'start_date': startDate.value.toString().split(' ')[0],
          'end_date': endDate.value.toString().split(' ')[0],
          'reason': reasonController.text.trim(),
        },
      );

      final result = json.decode(response.body);
      if (result['success'] == true) {
        fetchUserLeaves();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint("Error applying leave: $e");
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchUserLeaves() async {
    try {
      isLoading.value = true;
      final response = await http.get(Uri.parse(
          "${LaravelApiConfig.normalizedBase}/leave.php?action=get_user_leaves&firebase_uid=${AppSession.userId}"));
      
      if (response.statusCode == 200) {
        List data = json.decode(response.body);
        userLeaves.value = data.map((e) => LeaveModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint("Error fetching leaves: $e");
    } finally {
      isLoading.value = false;
    }
  }
}
