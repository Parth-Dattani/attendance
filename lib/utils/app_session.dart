import 'shared_preferences_helper.dart';

/// Signed-in user after Laravel API login (replaces Firebase Auth for session identity).
class AppSession {
  AppSession._();

  static String? userId;
  static String? userEmail;
  static String? userName;
  /// From `GET /client/user` when the API sends `role` (e.g. admin / user).
  static String? cachedApiRole;
  /// Laravel `user.id` / `employee_id` for `POST /client/employee-faces`.
  static int? laravelEmployeeId;
  static String? companyName;

  static bool get isLoggedIn =>
      userId != null && userId!.isNotEmpty;

  /// `POST /client/employee-faces` expects Laravel numeric `employee_id`.
  /// Uses [laravelEmployeeId] from API merge when set; otherwise tries parsing [userId]
  /// when it is numeric (common when `user.id` from login is the employee id).
  static int? get resolvedEmployeeIdForFaceApi {
    if (laravelEmployeeId != null) return laravelEmployeeId;
    final raw = userId?.trim();
    if (raw == null || raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  static void restoreFromPrefs() {
    final p = sharedPreferencesHelper.prefs;
    if (p == null) return;
    userId = p.getString(kPrefSessionUserId);
    userEmail = p.getString(kPrefSessionUserEmail);
    userName = p.getString(kPrefSessionUserName);
    cachedApiRole = p.getString(kPrefSessionApiRole);
    companyName = p.getString(kPrefCompanyName);
    final eid = p.getString(kPrefLaravelEmployeeId);
    laravelEmployeeId = int.tryParse(eid ?? '');
  }

  static Future<void> persist({
    required String userId,
    required String email,
    String? name,
  }) async {
    AppSession.userId = userId;
    AppSession.userEmail = email;
    AppSession.userName = name;
    await sharedPreferencesHelper.storePrefData(kPrefSessionUserId, userId);
    await sharedPreferencesHelper.storePrefData(kPrefSessionUserEmail, email);
    if (name != null && name.isNotEmpty) {
      await sharedPreferencesHelper.storePrefData(kPrefSessionUserName, name);
    } else {
      await sharedPreferencesHelper.clearPrefDataByKey(kPrefSessionUserName);
    }
  }

  /// Updates id/email/name/role/company name/employee from login or `GET /client/user`.
  static Future<void> mergeFromApiUserMap(Map<String, dynamic> map) async {
    var uid = userId ?? '';
    var email = userEmail ?? '';
    String? name = userName;

    final idCandidate =
        map['firebase_uid'] ?? map['firebaseUid'] ?? map['uid'] ?? map['id'];
    if (idCandidate != null) {
      final s = idCandidate.toString();
      if (s.isNotEmpty) uid = s;
    }
    final em = map['email']?.toString();
    if (em != null && em.isNotEmpty) email = em;
    final nm = map['name']?.toString();
    if (nm != null && nm.isNotEmpty) name = nm;

    if (uid.isEmpty) uid = userId ?? email;
    if (uid.isEmpty) return;

    final emailOut =
        email.isNotEmpty ? email : (userEmail ?? uid);

    await persist(userId: uid, email: emailOut, name: name);

    final role = map['role']?.toString();
    if (role != null && role.isNotEmpty) {
      cachedApiRole = role;
      await sharedPreferencesHelper.storePrefData(kPrefSessionApiRole, role);
    }

    final empRaw =
        map['employee_id'] ?? map['employeeId'] ?? map['id'];
    if (empRaw != null) {
      final parsed = empRaw is int ? empRaw : int.tryParse(empRaw.toString());
      if (parsed != null) {
        laravelEmployeeId = parsed;
        await sharedPreferencesHelper.storePrefData(
          kPrefLaravelEmployeeId,
          '$parsed',
        );
      }
    }

    final cn = map['company_name']?.toString();
    if (cn != null && cn.isNotEmpty) {
      companyName = cn;
      await sharedPreferencesHelper.storePrefData(kPrefCompanyName, cn);
    }
  }

  static void clearMemory() {
    userId = null;
    userEmail = null;
    userName = null;
    cachedApiRole = null;
    laravelEmployeeId = null;
    companyName = null;
  }
}
