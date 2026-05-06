import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connect_now/config/face_api.dart';
import 'package:connect_now/config/laravel_api_config.dart';
import 'package:connect_now/utils/shared_preferences_helper.dart';
import 'package:http/http.dart' as http;

class LaravelClientApiException implements Exception {
  LaravelClientApiException(this.message, {this.clientIssue, this.code});
  final String message;
  /// From JSON `flutter_client.issue` when the server signals a client-specific case.
  final String? clientIssue;
  /// From JSON `code` (e.g. [kFaceEmployeeMismatchCode] on mark-with-face 422).
  final String? code;

  @override
  String toString() => message;
}

class LaravelUnauthorizedException extends LaravelClientApiException {
  LaravelUnauthorizedException() : super('Session expired. Please sign in again.');
}

/// Called on HTTP 401 from protected routes (clear token + navigate to login).
typedef LaravelOnUnauthorized = Future<void> Function();

/// Laravel `/api/client/...` client. Face flows:
/// - [registerEmployeeFace] → `POST …/client/employee-faces` (Bearer, JSON; omit `embedding_model`)
/// - [markAttendanceWithFace] → `POST …/client/attendance/mark-with-face` (optional `employee_id`, `date`, `threshold`)
class LaravelClientApiService {
  LaravelClientApiService._();

  static LaravelOnUnauthorized? onUnauthorized;

  static void _assertEmbedding128(List<double> embedding, String context) {
    if (embedding.length != kFaceEmbeddingDim) {
      throw LaravelClientApiException(
        '$context: embedding must have $kFaceEmbeddingDim values, got ${embedding.length}.',
      );
    }
  }

  /// True when a Sanctum token is stored (API face attendance can run without Firestore embeddings).
  static bool get hasBearerToken {
    final p = sharedPreferencesHelper.prefs;
    if (p == null) return false;
    final t = p.getString(kPrefApiAuthToken);
    return t != null && t.isNotEmpty;
  }

  static Future<String> _bearerToken() async {
    if (sharedPreferencesHelper.prefs == null) {
      await sharedPreferencesHelper.getSharedPreferencesInstance();
    }
    final t = sharedPreferencesHelper.prefs?.getString(kPrefApiAuthToken);
    if (t == null || t.isEmpty) {
      throw LaravelClientApiException('Not logged in (no API token).');
    }
    return t;
  }

  static void _handleStatus(http.Response res) {
    if (res.statusCode == 401) {
      onUnauthorized?.call();
      throw LaravelUnauthorizedException();
    }
  }

  static Future<http.Response> _authorizedGet(Uri uri) async {
    final token = await _bearerToken();
    try {
      final res = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 30));
      _handleStatus(res);
      return res;
    } on LaravelUnauthorizedException {
      rethrow;
    } on SocketException catch (e) {
      throw LaravelClientApiException('Cannot reach API: ${e.message}');
    } on TimeoutException {
      throw LaravelClientApiException('Request timed out.');
    } on http.ClientException catch (e) {
      throw LaravelClientApiException('Network error: ${e.message}');
    }
  }

  static Future<http.Response> _authorizedPost(
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final token = await _bearerToken();
    final h = {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
      ...?headers,
    };
    try {
      final res = await http
          .post(uri, headers: h, body: body)
          .timeout(const Duration(seconds: 45));
      _handleStatus(res);
      return res;
    } on LaravelUnauthorizedException {
      rethrow;
    } on SocketException catch (e) {
      throw LaravelClientApiException('Cannot reach API: ${e.message}');
    } on TimeoutException {
      throw LaravelClientApiException('Request timed out.');
    } on http.ClientException catch (e) {
      throw LaravelClientApiException('Network error: ${e.message}');
    }
  }

  static Future<http.Response> _authorizedDelete(Uri uri) async {
    final token = await _bearerToken();
    try {
      final res = await http
          .delete(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 30));
      _handleStatus(res);
      return res;
    } on LaravelUnauthorizedException {
      rethrow;
    } on SocketException catch (e) {
      throw LaravelClientApiException('Cannot reach API: ${e.message}');
    } on TimeoutException {
      throw LaravelClientApiException('Request timed out.');
    } on http.ClientException catch (e) {
      throw LaravelClientApiException('Network error: ${e.message}');
    }
  }

  static String _faceEndpointErrorMessage(
    int status,
    String body, {
    required String hint403,
  }) {
    final base = _shortError(body, status);
    if (status == 403) {
      return '$base — $hint403';
    }
    return base;
  }

  static String _shortError(String body, int status) {
    try {
      final j = jsonDecode(body);
      if (j is Map && j['message'] is String) {
        return 'HTTP $status: ${j['message']}';
      }
      if (j is Map && j['errors'] is Map) {
        final errs = j['errors'] as Map;
        final parts = <String>[];
        for (final e in errs.values) {
          if (e is List) {
            parts.addAll(e.map((x) => x.toString()));
          } else {
            parts.add(e.toString());
          }
        }
        if (parts.isNotEmpty) {
          return 'HTTP $status: ${parts.join(' ')}';
        }
      }
    } catch (_) {}
    final short = body.length > 120 ? '${body.substring(0, 120)}…' : body;
    return 'HTTP $status${short.isNotEmpty ? ': $short' : ''}';
  }

  static String _formatLaravel422Message(Map<String, dynamic> m) {
    final msg = m['message']?.toString().trim();
    final errs = m['errors'];
    final parts = <String>[];
    if (msg != null && msg.isNotEmpty) parts.add(msg);
    if (errs is Map) {
      for (final e in errs.values) {
        if (e is List) {
          parts.addAll(e.map((x) => x.toString()));
        } else {
          parts.add(e.toString());
        }
      }
    }
    return parts.isNotEmpty ? parts.join(' ') : 'Invalid request (422).';
  }

  static String _employeeBriefFromJson(dynamic e) {
    if (e is! Map) return 'another employee';
    final m = Map<String, dynamic>.from(e);
    final name = m['name']?.toString().trim() ?? '';
    final code = m['employee_code']?.toString().trim() ?? '';
    if (name.isNotEmpty && code.isNotEmpty) return '$name ($code)';
    if (name.isNotEmpty) return name;
    final id = m['id'];
    return id != null ? 'employee #$id' : 'another employee';
  }

  /// **422** from mark-with-face (e.g. [kFaceEmployeeMismatchCode]) or generic validation.
  static LaravelClientApiException markFace422Exception(dynamic decoded) {
    if (decoded is! Map) {
      return LaravelClientApiException('Invalid request (422).');
    }
    final m = Map<String, dynamic>.from(decoded);
    final apiCode = m['code']?.toString();
    if (apiCode == kFaceEmployeeMismatchCode) {
      final matched = _employeeBriefFromJson(m['matched_employee']);
      final selected = _employeeBriefFromJson(m['selected_employee']);
      return LaravelClientApiException(
        'The photo matches $matched, but you selected $selected. '
        'Attendance was not recorded. Pick the correct employee or retake the photo.',
        code: apiCode,
      );
    }
    return LaravelClientApiException(
      _formatLaravel422Message(m),
      code: apiCode,
    );
  }

  /// `POST /client/logout` — revokes current token.
  static Future<void> logoutRemote() async {
    try {
      final token = await _bearerToken();
      await http
          .post(
            LaravelApiConfig.clientPath('logout'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {}
  }

  /// `GET /client/user`
  static Future<Map<String, dynamic>> fetchCurrentUser() async {
    final res = await _authorizedGet(LaravelApiConfig.clientPath('user'));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw LaravelClientApiException(_shortError(res.body, res.statusCode));
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(res.body);
    } catch (_) {
      throw LaravelClientApiException('Invalid JSON from /client/user.');
    }
    return _decodeSingleUser(decoded);
  }

  static Map<String, dynamic> _decodeSingleUser(dynamic decoded) {
    if (decoded is! Map) {
      throw LaravelClientApiException('Expected a JSON object from /client/user.');
    }
    final m = Map<String, dynamic>.from(decoded);
    if (m['user'] is Map) {
      return Map<String, dynamic>.from(m['user'] as Map);
    }
    final data = m['data'];
    if (data is Map) {
      final d = Map<String, dynamic>.from(data);
      if (d['user'] is Map) {
        return Map<String, dynamic>.from(d['user'] as Map);
      }
      return d;
    }
    return m;
  }

  /// `GET /client/employees` → `{ "employees": [ ... ] }`
  static Future<List<Map<String, dynamic>>> fetchEmployees() async {
    final res = await _authorizedGet(LaravelApiConfig.clientPath('employees'));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw LaravelClientApiException(_shortError(res.body, res.statusCode));
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(res.body);
    } catch (_) {
      throw LaravelClientApiException('Invalid JSON from /client/employees.');
    }
    return _decodeNamedList(decoded, 'employees');
  }

  /// Backward-compatible alias (older path name).
  static Future<List<Map<String, dynamic>>> fetchUsers() => fetchEmployees();

  static List<Map<String, dynamic>> _decodeNamedList(
    dynamic decoded,
    String primaryKey,
  ) {
    if (decoded is List) {
      return decoded
          .map((e) => e is Map<String, dynamic>
              ? e
              : Map<String, dynamic>.from(e as Map))
          .toList();
    }
    if (decoded is Map) {
      final m = Map<String, dynamic>.from(decoded);
      final v = m[primaryKey];
      if (v is List) {
        return v
            .map((e) => e is Map<String, dynamic>
                ? e
                : Map<String, dynamic>.from(e as Map))
            .toList();
      }
      for (final key in ['data', 'items']) {
        final alt = m[key];
        if (alt is List) {
          return alt
              .map((e) => e is Map<String, dynamic>
                  ? e
                  : Map<String, dynamic>.from(e as Map))
              .toList();
        }
      }
    }
    throw LaravelClientApiException(
      'Unexpected JSON shape (expected { "$primaryKey": [...] } or a raw array).',
    );
  }

  /// `GET /client/employee-faces?my_only=0|1`
  static Future<Map<String, dynamic>> fetchEmployeeFaces({
    bool myOnly = false,
  }) async {
    final base = LaravelApiConfig.clientPath('employee-faces');
    final uri = base.replace(
      queryParameters: {'my_only': myOnly ? '1' : '0'},
    );
    final res = await _authorizedGet(uri);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw LaravelClientApiException(_shortError(res.body, res.statusCode));
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(res.body);
    } catch (_) {
      throw LaravelClientApiException('Invalid JSON from /client/employee-faces.');
    }
    if (decoded is! Map) {
      throw LaravelClientApiException('Expected JSON object from /client/employee-faces.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  static String? _parseFlutterClientIssue(dynamic decoded) {
    if (decoded is! Map) return null;
    final fc = decoded['flutter_client'];
    if (fc is Map && fc['issue'] is String) return fc['issue'] as String;
    return null;
  }

  /// `POST /client/employee-faces` — Bearer + `Accept: application/json` + JSON body.
  /// Omits `embedding_model` so the server uses [kEmbeddingModelMobile].
  /// Success is typically **201** with `message` + `registration`.
  static Future<Map<String, dynamic>> registerEmployeeFace({
    required int employeeId,
    required List<double> embedding,
    String? label,
  }) async {
    _assertEmbedding128(embedding, 'Register face');
    final body = <String, dynamic>{
      'employee_id': employeeId,
      'embedding': embedding,
    };
    if (label != null && label.isNotEmpty) {
      body['label'] = label;
    }
    if (LaravelApiConfig.sendExplicitEmbeddingModelMobile) {
      body['embedding_model'] = kEmbeddingModelMobile;
    }
    final res = await _authorizedPost(
      LaravelApiConfig.clientPath('employee-faces'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      dynamic dec;
      try {
        dec = jsonDecode(res.body);
      } catch (_) {}
      if (res.statusCode == 422 && dec is Map) {
        final mm = Map<String, dynamic>.from(dec);
        throw LaravelClientApiException(
          _formatLaravel422Message(mm),
          code: mm['code']?.toString(),
        );
      }
      throw LaravelClientApiException(
        _faceEndpointErrorMessage(
          res.statusCode,
          res.body,
          hint403:
              "You may not have permission to register this employee's face.",
        ),
      );
    }
    try {
      final d = jsonDecode(res.body);
      if (d is Map) return Map<String, dynamic>.from(d);
    } catch (_) {}
    return {};
  }

  /// `DELETE /client/employee-faces/{id}`
  static Future<void> deleteEmployeeFace(int registrationId) async {
    final uri =
        LaravelApiConfig.clientPath('employee-faces/$registrationId');
    final res = await _authorizedDelete(uri);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw LaravelClientApiException(_shortError(res.body, res.statusCode));
    }
  }

  /// `POST /client/attendance/mark-with-face` — same 128-D pipeline as [registerEmployeeFace].
  /// Omits `embedding_model` (server defaults to [kEmbeddingModelMobile]).
  ///
  /// [employeeId]: optional UI selection; server verifies face matches that employee or returns
  /// **422** with `code: FACE_EMPLOYEE_MISMATCH` and `matched_employee` / `selected_employee`.
  ///
  /// **403** — month locked; **404** — no face match; **422** — validation / mismatch.
  static Future<Map<String, dynamic>> markAttendanceWithFace({
    required List<double> embedding,
    String? dateYmd,
    double? threshold,
    bool debug = false,
    int? employeeId,
  }) async {
    _assertEmbedding128(embedding, 'Mark attendance with face');
    final body = <String, dynamic>{
      'embedding': embedding,
    };
    if (dateYmd != null && dateYmd.isNotEmpty) body['date'] = dateYmd;
    final effectiveThreshold = threshold ?? LaravelApiConfig.markWithFaceThreshold;
    if (effectiveThreshold != null) {
      body['threshold'] = effectiveThreshold;
    }
    if (debug || LaravelApiConfig.markWithFaceDebug) {
      body['debug'] = true;
    }
    if (employeeId != null) body['employee_id'] = employeeId;
    if (LaravelApiConfig.sendExplicitEmbeddingModelMobile) {
      body['embedding_model'] = kEmbeddingModelMobile;
    }

    final res = await _authorizedPost(
      LaravelApiConfig.clientPath('attendance/mark-with-face'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    dynamic decoded;
    try {
      decoded = jsonDecode(res.body);
    } catch (_) {
      throw LaravelClientApiException('Invalid JSON from mark-with-face.');
    }

    if (res.statusCode == 404) {
      final issue = _parseFlutterClientIssue(decoded);
      final msg = decoded is Map && decoded['message'] is String
          ? decoded['message'] as String
          : 'No matching employee face found.';
      throw LaravelClientApiException(msg, clientIssue: issue);
    }

    if (res.statusCode == 422) {
      throw markFace422Exception(decoded);
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw LaravelClientApiException(
        _faceEndpointErrorMessage(
          res.statusCode,
          res.body,
          hint403:
              "This month's attendance may be locked (submitted/approved), or the employee is inactive.",
        ),
      );
    }

    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);
      if (map.containsKey('success') && map['success'] == false) {
        final issue = _parseFlutterClientIssue(map);
        final msg = map['message']?.toString() ??
            'No matching employee face found.';
        throw LaravelClientApiException(msg, clientIssue: issue);
      }
      return map;
    }
    return {};
  }
}
