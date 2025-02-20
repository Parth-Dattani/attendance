import 'package:connect_now/constant/color_config.dart';
import 'package:connect_now/controller/controller.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../constant/constant.dart';
import '../widgets/widget.dart';


class SplashScreen extends GetView<SplashController> {
  static const pageId = "/SplashScreen";

  @override
  Widget build(BuildContext context) {
    return Obx(() => CommonLoader(
      isLoading: controller.isLoading.value,
      body: Scaffold(
        backgroundColor: ColorsConfig.whiteColor,
        body: SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "DIDPOOL ",
                        style: TextStyle(
                            color: ColorsConfig.darkBlue, fontSize: 20
                        ),
                      ), Text(
                          "FIT ",
                          style:
                          CustomTextStyle.btnTextStyle

                      ),
                    ],
                  ),
                  Text(
                      "Every body can train ",
                      style: CustomTextStyle.hintTextStyle
                  ),
                ],
              ),
            )),
      ),
    ));
  }
}

/*
class SplashScreen extends GetView<SplashController>{

  static const pageId = "/SplashScreen";
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.red,
      child: SafeArea(
          child: Scaffold(
            body: Column(
              children: [
                // Stack(
                //   children: [
                //     ClipPath(
                //       clipper: CustomClipPath2(),
                //         child: Container(
                //           color: ColorsConfig.cirightBlue,
                //           height: 300.h,
                //         )),
                //     ClipPath(
                //       clipper: CustomClipPath(),
                //       child: Container(
                //         // alignment: Alignment.centerRight,
                //         color: ColorsConfig.lightBlueNavBar,
                //         padding: EdgeInsets.only(top: 70.h, left: 25.w),
                //         width: double.infinity,
                //         height: 260.h,
                //         child: Text(
                //           "Quick step App",
                //           style: TextStyle(
                //             color: ColorsConfig.whiteColor,
                //             fontSize: 30.sp,
                //             fontWeight: FontWeight.w600,
                //           ),
                //         ),
                //       ),
                //     ),
                //   ],
                // ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 40.w,
                    vertical: 30.h,
                  ),
                  child: Text(
                    "Join the best movements world has ever had around the community on map",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16.sp,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ),
          )),
    );
  }

}

class CustomClipPath extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    double w = size.width;
    double h = size.height;
    final path = Path();
    //path.moveTo(0, 100);
    path.lineTo(0, h);
    path.quadraticBezierTo(w * 0.5, h / 3, w, h - (h / 4));
    path.lineTo(w, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) {
    return true;
  }
}

class CustomClipPath2 extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    double w = size.width;
    double h = size.height;
    final path = Path();
    //path.moveTo(0, 100);
    path.lineTo(0, h - ((h / 2) - 40));
    path.quadraticBezierTo(w * 0.5, h / 2, w, h);
    path.lineTo(w, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) {
    return true;
  }
}

 */