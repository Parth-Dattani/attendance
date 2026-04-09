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

    return Drawer(
      child: Column(
        children: [
          FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: user != null
                ? FirebaseFirestore.instance.collection('users').doc(user.uid).get()
                : null,
            builder: (context, snapshot) {
              final name = snapshot.data?.data()?['name']?.toString() ??
                  user?.displayName ??
                  'User';
              final email = user?.email ?? '';
              final role =
                  snapshot.data?.data()?['role']?.toString() ?? 'user';

              return UserAccountsDrawerHeader(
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
                      ? (role == 'admin' ? 'Admin' : 'Employee')
                      : '$email · ${role == 'admin' ? 'Admin' : 'Employee'}',
                ),
              );
            },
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
