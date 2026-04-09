import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../screen/screen.dart';
import '../utils/shared_preferences_helper.dart';

class RegisterController extends GetxController {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  var isLoading = false.obs;
  var isPasswordVisible = false.obs;

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  Future<void> register() async {
    try {
      isLoading.value = true;

      // 1. Firebase Auth દ્વારા યુઝર ક્રિએટ કરો
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      // 2. Firestore માં યુઝરની પ્રોફાઇલ સેવ કરો
      await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'name': nameController.text.trim(),
        'email': emailController.text.trim(),
        'role': 'user', // અહીં ડિફોલ્ટ રોલ 'user' એડ કરી દીધો છે
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 3. SharedPreferences માં લોગિન સ્ટેટસ સેટ કરો
      await sharedPreferencesHelper.storeBoolPrefData('isLogin', true);

      // 4. સીધું જ Attendance Screen પર મોકલો (Auto-login)
      Get.offAllNamed(AttendanceScreen.pageId);

      // સફળતાનો મેસેજ
      Get.rawSnackbar(
        message: "Welcome ${nameController.text.trim()}! Account created successfully.",
        backgroundColor: Colors.green,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );

    } catch (e) {
      Get.snackbar("Registration Failed", e.toString(),
          backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isLoading.value = false;
    }
  }
}
