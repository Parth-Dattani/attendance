import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../screen/screen.dart';
import '../utils/app_session.dart';
import '../utils/shared_preferences_helper.dart';

class LoginController extends GetxController {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  var isLoading = false.obs;
  var isPasswordVisible = false.obs;

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  void _showSnack(
    String title,
    String message, {
    Color backgroundColor = Colors.red,
    Color colorText = Colors.white,
    Duration duration = const Duration(seconds: 3),
  }) {
    final body = title.isEmpty ? message : '$title\n$message';
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final ctx = Get.context ?? Get.key.currentContext;
      if (ctx == null) {
        debugPrint(body);
        return;
      }
      final messenger = ScaffoldMessenger.maybeOf(ctx);
      if (messenger != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(body, style: TextStyle(color: colorText)),
            backgroundColor: backgroundColor,
            duration: duration,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        debugPrint(body);
      }
    });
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

      // Firebase Login
      UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = userCredential.user;

      if (user != null) {
        // Fetch user data from Firestore to get role and name
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
          
          await AppSession.persist(
            userId: user.uid,
            email: user.email ?? email,
            name: userData['name'] ?? '',
          );

          // Store role in session
          if (userData['role'] != null) {
            AppSession.cachedApiRole = userData['role'];
            await sharedPreferencesHelper.storePrefData(kPrefSessionApiRole, userData['role']);
          }
        } else {
          // If doc doesn't exist, just persist basic auth info
          await AppSession.persist(
            userId: user.uid,
            email: user.email ?? email,
            name: user.displayName ?? '',
          );
        }

        await sharedPreferencesHelper.storeBoolPrefData('isLogin', true);
        
        _showSnack('Success', 'Login Successful', backgroundColor: Colors.green);
        
        // Go to Home Screen instead of Attendance directly if needed, 
        // but user requested to "enter the app", usually Home is the start.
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
