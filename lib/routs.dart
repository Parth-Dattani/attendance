import 'package:connect_now/binding/binding.dart';
import 'package:connect_now/screen/screen.dart';
import 'package:get/get.dart';

final List<GetPage> appPages = [

  GetPage(
      name: SplashScreen.pageId,
      page: ()=> SplashScreen(),
      binding: SplashBinding()
  ),

  GetPage(
      name: HomeScreen.pageId,
      page: ()=> HomeScreen(),
      binding: HomeBinding()
  ),

  GetPage(
      name: LoginScreen.pageId,
      page: ()=> LoginScreen(),
      binding: LoginBinding()
  ),

  GetPage(
      name: RegisterScreen.pageId,
      page: ()=> RegisterScreen(),
      binding: RegisterBinding()
  ),

  GetPage(
      name: AttendanceScreen.pageId,
      page: () => AttendanceScreen(),
      binding: AttendanceBinding()
  ),

  GetPage(
    name: UserListScreen.pageId,
    page: () => const UserListScreen(),
  ),

  GetPage(
    name: EmployeeFacesScreen.pageId,
    page: () => const EmployeeFacesScreen(),
  ),

  GetPage(
    name: AdminRegisterEmployeeFaceScreen.pageId,
    page: () => const AdminRegisterEmployeeFaceScreen(),
  ),

  GetPage(
    name: RegisterFaceScreen.pageId,
    page: () => const RegisterFaceScreen(),
  ),

  GetPage(
    name: CompanyOfficeAdminScreen.pageId,
    page: () => const CompanyOfficeAdminScreen(),
  ),

  GetPage(
    name: AssignCompanyAdminScreen.pageId,
    page: () => const AssignCompanyAdminScreen(),
  ),
];