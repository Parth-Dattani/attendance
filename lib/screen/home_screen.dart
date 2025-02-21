import 'package:connect_now/controller/controller.dart';
import 'package:connect_now/widgets/custom_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/framework.dart';
import 'package:get/get.dart';
import '../constant/color_config.dart';
import '../widgets/common_loader.dart';

class HomeScreen extends GetView<HomeController>{
  static const pageId = "/HomeScreen";

  @override
  Widget build(BuildContext context) {
    return Obx(() => CommonLoader(
      isLoading: controller.isLoading.value,
      body: Scaffold(
        backgroundColor: ColorsConfig.whiteColor,
        appBar: AppBar(
          backgroundColor: ColorsConfig.appColor3,
          elevation: 0,
          title: Text(
            "Home",
            style: TextStyle(color: ColorsConfig.whiteColor, fontSize: 20),
          ),
          centerTitle: true,

          leading: IconButton(onPressed: (){
            Scaffold.of(context).openDrawer();
          },
              icon: Icon(Icons.menu, color: ColorsConfig.whiteColor,)),
          actions: [
            IconButton(
              icon: Icon(Icons.logout,
                  color: ColorsConfig.errorColor),
              onPressed: () {
                controller.logout();
              },
            ),
          ],
        ),
        drawer: CommonDrawer(),
        body: SafeArea(
          child: Center(
            child: Text(
              "Home",
              style: TextStyle(
                color: ColorsConfig.darkBlue,
                fontSize: 20,
              ),
            ),
          ),
        ),
      ),
    ));
  }

}