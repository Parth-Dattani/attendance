import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/constant/text_style.dart';
import 'package:connect_now/screen/assign_company_admin_screen.dart';
import 'package:connect_now/screen/attendance_detail_screen.dart';
import 'package:connect_now/screen/face_scan_kiosk_screen.dart';
import 'package:connect_now/service/laravel_client_api_service.dart';
import 'package:connect_now/utils/app_session.dart';
import 'package:flutter/material.dart';
import 'package:connect_now/utils/user_role_utils.dart';
import 'package:get/get.dart';

/// Admin-only: list employees in the same company for kiosk check-in (no employee login).
class KioskEmployeePickScreen extends StatelessWidget {
  const KioskEmployeePickScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppSession.isLoggedIn) {
      return const Scaffold(
        body: Center(child: Text('Not signed in')),
      );
    }

    if (LaravelClientApiService.hasBearerToken) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Add attendance — pick employee',
            style: CustomTextStyle.appBarText,
          ),
          backgroundColor: ColorsConfig.appColor,
          iconTheme: const IconThemeData(color: Colors.white),
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'API sign-in does not use the Firebase employee list. '
                  'Use Smart face scan so each person is matched on the server by face.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey[800],
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    Get.to(() => const FaceScanKioskScreen());
                  },
                  icon: const Icon(Icons.face_retouching_natural),
                  label: const Text('Open smart face scan'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Add attendance — pick employee',
          style: CustomTextStyle.appBarText,
        ),
        backgroundColor: ColorsConfig.appColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(AppSession.userId!)
            .get(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data?.data();
          final role = data?['role']?.toString().trim();
          final effectiveRole =
              (role != null && role.isNotEmpty) ? role : (AppSession.cachedApiRole ?? 'user');
          if (!isAdminLikeRole(effectiveRole)) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Only an admin can use company kiosk mode.'),
              ),
            );
          }
          final companyId = data?['companyId']?.toString().trim();
          if (companyId == null || companyId.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Set your company first (same company as employees), then try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () =>
                          Get.toNamed(AssignCompanyAdminScreen.pageId),
                      child: const Text('Assign company'),
                    ),
                  ],
                ),
              ),
            );
          }

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('companyId', isEqualTo: companyId)
                .snapshots(),
            builder: (context, qs) {
              if (qs.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (qs.hasError) {
                return Center(child: Text('Error: ${qs.error}'));
              }
              final docs = qs.data?.docs ?? [];
              final employees = docs
                  .where((d) => d.data()['role']?.toString() == 'user')
                  .toList()
                ..sort((a, b) {
                  final na = (a.data()['name'] ?? '').toString().toLowerCase();
                  final nb = (b.data()['name'] ?? '').toString().toLowerCase();
                  return na.compareTo(nb);
                });

              if (employees.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No employees found for this company. Register users with this company ID.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: employees.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1),
                itemBuilder: (context, i) {
                  final d = employees[i];
                  final m = d.data();
                  final name = m['name']?.toString() ?? 'Unknown';
                  final email = m['email']?.toString() ?? '';
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: ColorsConfig.appColor.withOpacity(0.2),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: ColorsConfig.appColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(name),
                    subtitle:
                        email.isEmpty ? null : Text(email, maxLines: 1),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Get.to(
                        () => AttendanceDetailScreen(
                          recordId: null,
                          kioskEmployeeUid: d.id,
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
