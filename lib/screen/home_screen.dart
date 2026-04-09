import 'package:connect_now/controller/controller.dart';
import 'package:connect_now/screen/attendance_screen.dart';
import 'package:connect_now/widgets/custom_drawer.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constant/color_config.dart';
import '../widgets/common_loader.dart';

class HomeScreen extends GetView<HomeController> {
  static const pageId = "/HomeScreen";

  @override
  Widget build(BuildContext context) {
    return Obx(() => CommonLoader(
          isLoading: controller.isLoading.value,
          body: Scaffold(
            backgroundColor: Colors.grey[50],
            appBar: AppBar(
              backgroundColor: ColorsConfig.appColor,
              elevation: 0,
              title: Text(
                "Home",
                style: TextStyle(
                  color: ColorsConfig.whiteColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              centerTitle: true,
              leading: Builder(
                builder: (ctx) => IconButton(
                  onPressed: () => Scaffold.of(ctx).openDrawer(),
                  icon: Icon(Icons.menu, color: ColorsConfig.whiteColor),
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.logout, color: ColorsConfig.errorColor),
                  onPressed: controller.logout,
                ),
              ],
            ),
            drawer: const CommonDrawer(),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      controller.displayName.value.isEmpty
                          ? "Welcome"
                          : "Welcome, ${controller.displayName.value}",
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Manage your attendance from one place.",
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(
                        avatar: Icon(
                          controller.userRole.value == 'admin'
                              ? Icons.admin_panel_settings_outlined
                              : Icons.person_outline,
                          size: 18,
                          color: ColorsConfig.appColor,
                        ),
                        label: Text(
                          controller.userRole.value == 'admin'
                              ? "Administrator"
                              : "Employee",
                        ),
                        backgroundColor:
                            ColorsConfig.appColor.withOpacity(0.08),
                      ),
                    ),
                    const SizedBox(height: 28),
                    _ActionCard(
                      icon: Icons.calendar_month_rounded,
                      title: "Attendance",
                      subtitle: "Dashboard, check-in, history & reports",
                      color: ColorsConfig.appColor,
                      onTap: () =>
                          Get.toNamed(AttendanceScreen.pageId),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.blue.shade100,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lightbulb_outline,
                              color: Colors.blue.shade700, size: 26),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Quick tip",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade900,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  "Check In when you arrive and Check Out when you leave so your hours stay accurate.",
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.blue.shade900
                                        .withOpacity(0.85),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ));
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}
