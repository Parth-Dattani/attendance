import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/screen/screen.dart';
import 'package:connect_now/service/laravel_client_api_service.dart';
import 'package:connect_now/utils/user_role_utils.dart';
import 'package:connect_now/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CommonDrawer extends StatelessWidget {
  const CommonDrawer({super.key});

  Future<void> _logout() async {
    Get.back();
    await LaravelClientApiService.logoutRemote();
    AppSession.clearMemory();
    await sharedPreferencesHelper.clearPrefData();
    await sharedPreferencesHelper.clearPrefDataByKey('email');
    await sharedPreferencesHelper.clearPrefDataByKey('password');
    await sharedPreferencesHelper.clearPrefDataByKey('isLogin');
    Get.offAllNamed(LoginScreen.pageId);
  }

  @override
  Widget build(BuildContext context) {
    if (!AppSession.isLoggedIn) {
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

    if (LaravelClientApiService.hasBearerToken) {
      return Drawer(
        child: _drawerColumn(
          context,
          name: AppSession.userName ?? 'User',
          email: AppSession.userEmail ?? '',
          role: AppSession.cachedApiRole ?? 'user',
        ),
      );
    }

    return Drawer(
      child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(AppSession.userId!)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data?.data();
          final name = AppSession.userName ??
              data?['name']?.toString() ??
              'User';
          final email = AppSession.userEmail ??
              data?['email']?.toString() ??
              '';
          final role = AppSession.cachedApiRole ??
              data?['role']?.toString() ??
              'user';

          return _drawerColumn(context, name: name, email: email, role: role);
        },
      ),
    );
  }

  Widget _drawerColumn(
    BuildContext context, {
    required String name,
    required String email,
    required String role,
  }) {
    final isAdminLike = isAdminLikeRole(role);
    final roleLabel = isAdminLike ? 'Admin' : 'Employee';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
            email.isEmpty ? roleLabel : '$email · $roleLabel',
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _buildDrawerItem(
                context: context,
                icon: Icons.home_outlined,
                title: 'Home',
                onTap: () {
                  Get.back();
                  Get.offAllNamed(HomeScreen.pageId);
                },
              ),
              _buildDrawerItem(
                context: context,
                icon: Icons.calendar_month_rounded,
                title: 'Attendance',
                onTap: () {
                  Get.back();
                  Get.offAllNamed(AttendanceScreen.pageId);
                },
              ),
              _buildDrawerItem(
                context: context,
                icon: Icons.people_outline,
                title: 'Employees',
                onTap: () {
                  Get.back();
                  Get.toNamed(UserListScreen.pageId);
                },
              ),
              _buildDrawerItem(
                context: context,
                icon: Icons.face_unlock_outlined,
                title: 'Face registrations',
                onTap: () {
                  Get.back();
                  Get.toNamed(EmployeeFacesScreen.pageId);
                },
              ),
              if (isAdminLike)
                _buildDrawerItem(
                  context: context,
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Register employee face',
                  onTap: () {
                    Get.back();
                    Get.toNamed(AdminRegisterEmployeeFaceScreen.pageId);
                  },
                ),
              _buildDrawerItem(
                context: context,
                icon: Icons.face_retouching_natural,
                title: 'Register face on this phone',
                onTap: () {
                  Get.back();
                  Get.toNamed(RegisterFaceScreen.pageId);
                },
              ),
            ],
          ),
        ),
        _buildDrawerItem(
          context: context,
          icon: Icons.logout,
          title: 'Logout',
          color: ColorsConfig.errorColor,
          onTap: _logout,
        ),
        const SizedBox(height: 16),
      ],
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
