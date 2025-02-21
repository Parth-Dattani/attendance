
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CommonDrawer extends StatelessWidget {
  const CommonDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text("User Name"),
            accountEmail: Text("user@example.com"),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 50, color: Colors.blue),
            ),
          ),
          _buildDrawerItem(
            icon: Icons.home,
            title: "Home",
            onTap: () => Get.toNamed('/home'),
          ),
          _buildDrawerItem(
            icon: Icons.settings,
            title: "Settings",
            onTap: () => Get.toNamed('/settings'),
          ),
          _buildDrawerItem(
            icon: Icons.info,
            title: "About",
            onTap: () => Get.toNamed('/about'),
          ),
          const Spacer(),
          _buildDrawerItem(
            icon: Icons.logout,
            title: "Logout",
            onTap: () {
              // Handle logout logic
              Get.offAllNamed('/login');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({required IconData icon, required String title, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(title, style: TextStyle(fontSize: 16)),
      onTap: onTap,
    );
  }
}


// import 'package:flutter/material.dart';
//
// class CustomDrawer extends StatelessWidget {
//   final String userName;
//   final String userEmail;
//   final String profileImageUrl;
//   final bool isDarkMode;
//   final VoidCallback onProfileTap;
//   final VoidCallback onLogout;
//
//   const CustomDrawer({
//     Key? key,
//     required this.userName,
//     required this.userEmail,
//     required this.profileImageUrl,
//     required this.isDarkMode,
//     required this.onProfileTap,
//     required this.onLogout,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return Drawer(
//       child: Column(
//         children: [
//           // Drawer Header (Profile Section)
//           UserAccountsDrawerHeader(
//             accountName: Text(
//               userName,
//               style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//             ),
//             accountEmail: Text(
//               userEmail,
//               style: TextStyle(fontSize: 14),
//             ),
//             currentAccountPicture: GestureDetector(
//               onTap: onProfileTap,
//               child: CircleAvatar(
//                 backgroundImage: NetworkImage(profileImageUrl),
//                 backgroundColor: Colors.grey[200],
//               ),
//             ),
//             decoration: BoxDecoration(
//               color: isDarkMode ? Colors.black : Colors.blueAccent,
//             ),
//           ),
//
//           // Menu Items
//           ListTile(
//             leading: Icon(Icons.home, color: isDarkMode ? Colors.white : Colors.black),
//             title: Text("Home"),
//             onTap: () {
//               Navigator.pop(context);
//               // Navigate to Home Screen
//             },
//           ),
//           ListTile(
//             leading: Icon(Icons.person, color: isDarkMode ? Colors.white : Colors.black),
//             title: Text("Profile"),
//             onTap: onProfileTap,
//           ),
//           ListTile(
//             leading: Icon(Icons.settings, color: isDarkMode ? Colors.white : Colors.black),
//             title: Text("Settings"),
//             onTap: () {
//               Navigator.pop(context);
//               // Navigate to Settings Screen
//             },
//           ),
//           ListTile(
//             leading: Icon(Icons.info, color: isDarkMode ? Colors.white : Colors.black),
//             title: Text("About"),
//             onTap: () {
//               Navigator.pop(context);
//               // Navigate to About Screen
//             },
//           ),
//
//           const Spacer(),
//
//           // Logout Button
//           ListTile(
//             leading: Icon(Icons.logout, color: Colors.red),
//             title: Text("Logout", style: TextStyle(color: Colors.red)),
//             onTap: onLogout,
//           ),
//
//           const SizedBox(height: 20),
//         ],
//       ),
//     );
//   }
// }
