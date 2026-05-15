import 'shared_preferences_helper.dart';

class AppSession {
  AppSession._();

  static String? userId;
  static String? userEmail;
  static String? userName;
  static String? cachedApiRole;

  // ૧. એપ જ્યારે પણ શરૂ થાય (Splash Screen માં) ત્યારે આ કોલ કરવું
  static void restoreFromPrefs() {
    final p = sharedPreferencesHelper.prefs;
    if (p == null) return;
    userId = p.getString(kPrefSessionUserId);
    userEmail = p.getString(kPrefSessionUserEmail);
    userName = p.getString(kPrefSessionUserName);
    cachedApiRole = p.getString(kPrefSessionApiRole);
  }

  // ૨. લોગિન વખતે ડેટા સાચવવા માટે
  static Future<void> persist({
    required String userId,
    required String email,
    String? name,
    String? role,
  }) async {
    AppSession.userId = userId;
    AppSession.userEmail = email;
    AppSession.userName = name;
    AppSession.cachedApiRole = role;

    await sharedPreferencesHelper.storePrefData(kPrefSessionUserId, userId);
    await sharedPreferencesHelper.storePrefData(kPrefSessionUserEmail, email);
    if (name != null) await sharedPreferencesHelper.storePrefData(kPrefSessionUserName, name);
    if (role != null) await sharedPreferencesHelper.storePrefData(kPrefSessionApiRole, role);
  }

  // ૩. લોગિન છે કે નહીં તે ચેક કરવા
  static bool get isLoggedIn => userId != null && userId!.isNotEmpty;

  // ૪. લોગઆઉટ વખતે
  static void clearMemory() {
    userId = null;
    userEmail = null;
    userName = null;
    cachedApiRole = null;
  }
}