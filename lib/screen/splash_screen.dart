import 'dart:async';
import 'package:connect_now/constant/color_config.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/controller.dart';

class SplashScreen extends GetView<SplashController> {
  static const pageId = "/SplashScreen";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.8, end: 1.2),
          duration: Duration(seconds: 1),
          curve: Curves.easeInOut,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: child,
            );
          },
          // SplashScreen na build function ma:
          onEnd: () {
            // Check karo ke controller memory ma che ke nahi
            if (Get.isRegistered<SplashController>()) {
              Future.delayed(const Duration(milliseconds: 100), () {
                Get.find<SplashController>().restartAnimation();
              });
            }
          },
          child: Text(
            "Attendance",
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: ColorsConfig.blueBorderColor,
            ),
          ),
        ),
      ),
    );
  }
}
