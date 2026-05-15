import 'dart:async';
import 'package:connect_now/constant/color_config.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/controller.dart';
import '../controller/splash_controller.dart'; // તમારો પાથ ચેક કરજો

class SplashScreen extends StatelessWidget {
  static const pageId = "/SplashScreen";

  @override
  Widget build(BuildContext context) {
    // કંટ્રોલરને અહિયાં ઈન્જેક્ટ કરો જેથી એરર ન આવે
    final controller = Get.put(SplashController());

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // મેઈન લોગો અને એનિમેશન
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(seconds: 1),
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.scale(
                    scale: 0.8 + (value * 0.2), // સ્કેલ એનિમેશન
                    child: child,
                  ),
                );
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // તમારો એપ લોગો (જો હોય તો) અથવા આઈકન
                  const Icon(Icons.verified_user, size: 80, color: Colors.indigo),
                  const SizedBox(height: 20),
                  const Text(
                    "Attendance App",
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // નીચેની સાઈડ લોડિંગ ઈન્ડિકેટર
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.indigo.withOpacity(0.5)),
                strokeWidth: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}