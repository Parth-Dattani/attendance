import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controller/leave_controller.dart';
import '../constant/color_config.dart';

class ApplyLeaveScreen extends StatelessWidget {
  static const pageId = "/ApplyLeaveScreen";
  final controller = Get.put(LeaveController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Apply Leave", style: TextStyle(color: Colors.white)),
        backgroundColor: ColorsConfig.appColor,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Leave Type", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Obx(() => DropdownButtonFormField<String>(
                  value: controller.selectedType.value,
                  items: controller.leaveTypes
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => controller.selectedType.value = v!,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: Colors.grey[100],
                  ),
                )),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _buildDatePicker(context, "Start Date", controller.startDate)),
                const SizedBox(width: 15),
                Expanded(child: _buildDatePicker(context, "End Date", controller.endDate)),
              ],
            ),
            const SizedBox(height: 20),
            const Text("Reason", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: controller.reasonController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Enter your reason here...",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
            const SizedBox(height: 40),
            Obx(() => ElevatedButton(
                  onPressed: controller.isLoading.value ? null : () async {
                    bool success = await controller.applyLeave();
                    if (success) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Leave applied successfully"), backgroundColor: Colors.green),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Failed to apply leave"), backgroundColor: Colors.red),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ColorsConfig.appColor,
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: controller.isLoading.value
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("SUBMIT REQUEST", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildDatePicker(BuildContext context, String label, Rx<DateTime> dateObs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        InkWell(
          onTap: () async {
            DateTime? picked = await showDatePicker(
              context: context,
              initialDate: dateObs.value,
              firstDate: DateTime.now(),
              lastDate: DateTime(2100),
            );
            if (picked != null) dateObs.value = picked;
          },
          child: Obx(() => Container(
                padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.grey[100],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(DateFormat('dd-MM-yyyy').format(dateObs.value)),
                    const Icon(Icons.calendar_today, size: 18),
                  ],
                ),
              )),
        ),
      ],
    );
  }
}
