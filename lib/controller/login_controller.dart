import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../screen/screen.dart';
import '../utils/app_session.dart';
import '../utils/shared_preferences_helper.dart';

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../utils/app_session.dart'; // તમારો પાથ ચેક કરી લેજો

class LoginController extends GetxController {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  var isLoading = false.obs;
  var isPasswordVisible = false.obs;

  final String apiUrl = 'http://10.41.216.184/payroll/auth.php'; // તમારી API લિંક

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  // --- MySQL માં ડેટા સિંક કરવાનું ફંક્શન ---
  Future<void> syncUserToMySQL(String uid, String email, String name) async {
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "firebase_uid": uid,
          "name": name,
          "email": email,
        }),
      );
      debugPrint("MySQL Sync Response: ${response.body}");
    } catch (e) {
      debugPrint("MySQL Sync Error: $e");
    }
  }

  void _showSnack(String title, String message, {Color backgroundColor = Colors.red, Color colorText = Colors.white}) {
    // SchedulerBinding ની જરૂર નથી જો આપણે Get.context વાપરીએ
    final context = Get.context;

    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("$title: $message", style: TextStyle(color: colorText)),
          backgroundColor: backgroundColor,
          behavior: SnackBarBehavior.floating, // આનાથી સ્નેકબાર હવામાં તરતો દેખાશે
          margin: const EdgeInsets.all(10),
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      // જો કોન્ટેક્સ્ટ ન મળે તો પ્રિન્ટ કરો
      debugPrint("$title: $message");
    }
  }

  Future<void> login() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      _showSnack('Error', 'Please fill all fields');
      return;
    }

    try {
      isLoading.value = true;
      final email = emailController.text.trim();
      final password = passwordController.text.trim();

      // ૧. Firebase Login
      UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = userCredential.user;

      if (user != null) {
        String finalName = "";

        // ૨. Fetch user data from Firestore
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          finalName = userData['name'] ?? 'User';

          await AppSession.persist(
            userId: user.uid,
            email: user.email ?? email,
            name: finalName,
          );

          if (userData['role'] != null) {
            AppSession.cachedApiRole = userData['role'];
            // await sharedPreferencesHelper.storePrefData('role', userData['role']);
          }
        } else {
          finalName = user.displayName ?? 'User';
          await AppSession.persist(
            userId: user.uid,
            email: user.email ?? email,
            name: finalName,
          );
        }

        // ૩. મહત્વનું: MySQL માં ડેટા સિંક કરો
        await syncUserToMySQL(user.uid, user.email ?? email, finalName);

        // ૪. સેશન સેવ કરો અને હોમ પર જાઓ
        await sharedPreferencesHelper.storeBoolPrefData('isLogin', true);

        _showSnack('Success', 'Login Successful', backgroundColor: Colors.green);
        Get.offAllNamed(HomeScreen.pageId);
      }
    } on FirebaseAuthException catch (e) {
      _showSnack('Login Failed', e.message ?? 'An error occurred');
    } catch (e) {
      _showSnack('Login Failed', e.toString());
    } finally {
      isLoading.value = false;
    }
  }
}