import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/screen/screen.dart';
import 'package:connect_now/utils/utils.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CommonDrawer extends StatelessWidget {
  const CommonDrawer({super.key});

  Future<void> _logout() async {
    Get.back();
    await FirebaseAuth.instance.signOut();
    await sharedPreferencesHelper.clearPrefData();
    await sharedPreferencesHelper.clearPrefDataByKey('email');
    await sharedPreferencesHelper.clearPrefDataByKey('password');
    await sharedPreferencesHelper.clearPrefDataByKey('isLogin');
    Get.offAllNamed(LoginScreen.pageId);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Drawer(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Not signed in',
              style: TextStyle(color: Colors.grey[700]),
            ),
          ),
        ),
      );
    }

    return Drawer(
      child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future:
            FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data?.data();
          final name = data?['name']?.toString() ??
              user.displayName ??
              'User';
          final email = user.email ?? '';
          final role = data?['role']?.toString() ?? 'user';
          final isAdmin = role == 'admin';

          return Column(
            children: [
              UserAccountsDrawerHeader(
                decoration: BoxDecoration(
                  color: ColorsConfig.appColor,
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: TextStyle(
                      fontSize: 28,
                      color: ColorsConfig.appColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                accountName: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                accountEmail: Text(
                  email.isEmpty
                      ? (isAdmin ? 'Admin' : 'Employee')
                      : '$email · ${isAdmin ? 'Admin' : 'Employee'}',
                ),
              ),
              _buildDrawerItem(
                context: context,
                icon: Icons.home_outlined,
                title: "Home",
                onTap: () {
                  Get.back();
                  Get.offAllNamed(HomeScreen.pageId);
                },
              ),
              _buildDrawerItem(
                context: context,
                icon: Icons.calendar_month_rounded,
                title: "Attendance",
                onTap: () {
                  Get.back();
                  Get.offAllNamed(AttendanceScreen.pageId);
                },
              ),
              if (!isAdmin)
                _buildDrawerItem(
                  context: context,
                  icon: Icons.face_retouching_natural,
                  title: "Register face",
                  onTap: () {
                    Get.back();
                    Get.toNamed(RegisterFaceScreen.pageId);
                  },
                ),
              const Spacer(),
              _buildDrawerItem(
                context: context,
                icon: Icons.logout,
                title: "Logout",
                color: ColorsConfig.errorColor,
                onTap: _logout,
              ),
              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDrawerItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    final c = color ?? ColorsConfig.appColor;
    return ListTile(
      leading: Icon(icon, color: c),
      title: Text(
        title,
        style: TextStyle(fontSize: 16, color: color ?? Colors.black87),
      ),
      onTap: onTap,
    );
  }
}
