import 'package:flutter/material.dart';
import 'constant.dart';



class AppTextStyle {

  static const textFontSize7 = 7.0;
  static const textFontSize14 = 14.0;
  static const textFontSize18 = 18.0;
  static const textFontSize20 = 20.0;
  static const textFontSize22 = 22.0;
  static const textFontSize24 = 24.0;
  static const textFontSize25 = 25.0;
  static const textFontSize26 = 28.0;
  static const textFontSize27 = 28.0;
  static const textFontSize28 = 28.0;
  static const textFontSize35 = 35.0;
}

class CustomTextStyle{
  static TextStyle formHeaderText =  TextStyle(
      fontSize: AppTextStyle.textFontSize22,
      fontWeight: FontWeight.w300,
      color: ColorsConfig.whiteColor);

  static TextStyle appBarText =  TextStyle(
      fontSize: AppTextStyle.textFontSize24,
      fontWeight: FontWeight.w300,
      color: ColorsConfig.whiteColor);

  static TextStyle hintTextStyle =  TextStyle (
     fontWeight: FontWeight.w200,
     fontSize: 16,
   color: ColorsConfig.blackColor
 );

  static TextStyle btnTextStyle =  TextStyle (
      fontWeight: FontWeight.w200,
      fontSize: AppTextStyle.textFontSize22,
      color: ColorsConfig.blackColor
  );

  static TextStyle dialogTitleStyle =  TextStyle (
      fontWeight: FontWeight.w500,
      fontSize: AppTextStyle.textFontSize28,
      color: ColorsConfig.darkBlueColor
  );

  static TextStyle subtitleText =  TextStyle(
      fontSize: AppTextStyle.textFontSize14,
      color: ColorsConfig.blackColor);

  static TextStyle titleTextStyle =  TextStyle(
      fontSize: AppTextStyle.textFontSize28,
      fontWeight: FontWeight.w400,
      color: ColorsConfig.appColor);

}