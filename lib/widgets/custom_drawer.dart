import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/screen/screen.dart';
import 'package:connect_now/utils/user_role_utils.dart';
import 'package:connect_now/utils/utils.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CommonDrawer extends StatelessWidget {
  const CommonDrawer({super.key});

  Future<void> _logout() async {
    Get.back();
    await FirebaseAuth.instance.signOut();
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
          final name = data?['name']?.toString() ?? AppSession.userName ?? 'User';
          final email = data?['email']?.toString() ?? AppSession.userEmail ?? '';
          final role = data?['role']?.toString() ?? AppSession.cachedApiRole ?? 'user';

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
    final isSuperAdmin = role == 'super_admin';
    
    String roleLabel = 'Employee';
    if (isSuperAdmin) {
      roleLabel = 'Super Admin';
    } else if (isAdminLike) {
      roleLabel = 'Admin';
    }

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
                  Get.toNamed(AttendanceScreen.pageId); // Changed offAllNamed to toNamed
                },
              ),
              
              if (isAdminLike) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 8, bottom: 4),
                  child: Text("Admin Features", style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                _buildDrawerItem(
                  context: context,
                  icon: Icons.people_outline,
                  title: 'Employees List',
                  onTap: () {
                    Get.back();
                    Get.toNamed(UserListScreen.pageId);
                  },
                ),
                _buildDrawerItem(
                  context: context,
                  icon: Icons.location_on_outlined,
                  title: 'Office Location',
                  onTap: () {
                    Get.back();
                    Get.toNamed(CompanyOfficeAdminScreen.pageId);
                  },
                ),
                if (isSuperAdmin)
                  _buildDrawerItem(
                    context: context,
                    icon: Icons.business_outlined,
                    title: 'Assign Company',
                    onTap: () {
                      Get.back();
                      Get.toNamed(AssignCompanyAdminScreen.pageId);
                    },
                  ),
              ],
              
              const Divider(),
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 8, bottom: 4),
                child: Text("Face ID", style: TextStyle(color: Colors.grey[600], fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              _buildDrawerItem(
                context: context,
                icon: Icons.face_retouching_natural,
                title: 'Register My Face',
                onTap: () {
                  Get.back();
                  Get.toNamed(RegisterFaceScreen.pageId);
                },
              ),
              if (isAdminLike)
                _buildDrawerItem(
                  context: context,
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Register Employee Face',
                  onTap: () {
                    Get.back();
                    Get.toNamed(AdminRegisterEmployeeFaceScreen.pageId);
                  },
                ),
            ],
          ),
        ),
        const Divider(),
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
