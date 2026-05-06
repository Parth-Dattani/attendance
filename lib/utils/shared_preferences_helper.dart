import 'package:shared_preferences/shared_preferences.dart';

/// Device mode toggles: shared phone sign-out vs company kiosk (admin drawer).
const String kPrefSharedTerminalLogout = 'pref_shared_terminal_logout';
const String kPrefCompanyKiosk = 'pref_company_kiosk';
const String kPrefApiAuthToken = 'pref_api_auth_token';
const String kPrefSessionUserId = 'pref_session_user_id';
const String kPrefSessionUserEmail = 'pref_session_user_email';
const String kPrefSessionUserName = 'pref_session_user_name';
const String kPrefSessionApiRole = 'pref_session_api_role';
const String kPrefLaravelEmployeeId = 'pref_laravel_employee_id';
const String kPrefCompanyName = 'pref_company_name';

class SharedPreferencesHelper {
  SharedPreferences? prefs;

  Future getSharedPreferencesInstance() async {
    prefs = await SharedPreferences.getInstance();
  }

  Future storeBoolPrefData(String key, bool res) async {
    await prefs!.setBool(key, res);
  }

  Future storePrefData(String key, String res) async {
    if (prefs == null) {
      await getSharedPreferencesInstance();
    }
    await prefs!.setString(key, res);
  }

  Future<bool> retrievePrefBoolData(String key) async {
    return prefs!.getBool(key) ?? false;
  }

  Future<String?> retrievePrefStringData(String key) async {
    if (prefs == null) {
      await getSharedPreferencesInstance();
    }
    return prefs?.getString(key);
  }

  Future clearPrefData() async {
    await prefs!.clear();
  }

  Future clearPrefDataByKey(String key) async {
    await prefs!.remove(key);
  }

}

SharedPreferencesHelper sharedPreferencesHelper = SharedPreferencesHelper();
