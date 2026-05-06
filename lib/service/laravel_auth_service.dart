import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connect_now/config/laravel_api_config.dart';
import 'package:http/http.dart' as http;

/// Thrown when Laravel `POST /client/login` fails or returns an unexpected body.
class LaravelAuthException implements Exception {
  LaravelAuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Parsed login payload: use [userId] as Firestore `users/{userId}` (same as former Firebase uid).
class LaravelLoginResult {
  LaravelLoginResult({
    required this.token,
    required this.userId,
    required this.email,
    this.name,
    this.loginUserMap,
  });

  final String token;
  final String userId;
  final String email;
  final String? name;
  /// Raw `user` object from login JSON (for [AppSession.mergeFromApiUserMap]).
  final Map<String, dynamic>? loginUserMap;
}

/// Calls your Laravel `Route::prefix('client')->post('/login', ...)` endpoint.
class LaravelAuthService {
  LaravelAuthService._();

  /// `{API_BASE_URL}/client/login` or [LaravelApiConfig.loginUriOverride].
  static Uri _loginUri() {
    return LaravelApiConfig.loginUriOverride ?? LaravelApiConfig.clientPath('login');
  }

  static Map<String, dynamic> _asJsonMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw LaravelAuthException('Unexpected login response shape.');
  }

  /// Laravel JSON login; returns token + user id for the app session.
  static Future<LaravelLoginResult> login({
    required String email,
    required String password,
  }) async {
    final uri = _loginUri();

    http.Response res;
    try {
      res = await http
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 30));
    } on SocketException catch (e) {
      throw LaravelAuthException(
        'Cannot reach ${uri.host}:${uri.port}. Set API_BASE_URL in assets/env/app.env '
        '(on a real device use your PC LAN IP, not 10.0.2.2). ${e.message}',
      );
    } on TimeoutException {
      throw LaravelAuthException('Login request timed out.');
    } on http.ClientException catch (e) {
      throw LaravelAuthException('Network error: ${e.message}');
    }

    // Some Laravel setups only accept form bodies on this route.
    if (res.statusCode == 415) {
      try {
        res = await http
            .post(
              uri,
              headers: const {'Accept': 'application/json'},
              body: {'email': email, 'password': password},
            )
            .timeout(const Duration(seconds: 30));
      } on SocketException catch (e) {
        throw LaravelAuthException(e.message);
      } on TimeoutException {
        throw LaravelAuthException('Login request timed out.');
      } on http.ClientException catch (e) {
        throw LaravelAuthException('Network error: ${e.message}');
      }
    }

    if (res.statusCode == 200 || res.statusCode == 201) {
      dynamic decoded;
      try {
        decoded = jsonDecode(res.body);
      } catch (_) {
        throw LaravelAuthException('Invalid JSON from login API.');
      }
      final map = _asJsonMap(decoded);
      final token = _extractToken(map);
      if (token == null || token.isEmpty) {
        throw LaravelAuthException(
          'Login succeeded but no token was found. Return one of: token, access_token, '
          'plainTextToken, or data.token (JSON). Body preview: ${_bodyPreview(res.body)}',
        );
      }
      return _buildLoginResult(map, token, requestEmail: email);
    }

    throw LaravelAuthException(_parseErrorBody(res.body, res.statusCode));
  }

  static LaravelLoginResult _buildLoginResult(
    Map<String, dynamic> map,
    String token, {
    required String requestEmail,
  }) {
    var userId = '';
    var resolvedEmail = requestEmail.trim();
    String? name;
    Map<String, dynamic>? loginUserMap;

    final user = map['user'];
    if (user is Map) {
      final u = Map<String, dynamic>.from(user);
      loginUserMap = u;
      final idCandidate =
          u['firebase_uid'] ?? u['firebaseUid'] ?? u['uid'] ?? u['id'];
      if (idCandidate != null) {
        userId = idCandidate.toString();
      }
      final ue = u['email']?.toString();
      if (ue != null && ue.isNotEmpty) resolvedEmail = ue;
      name = u['name']?.toString();
    }

    if (userId.isEmpty) {
      userId = resolvedEmail;
    }
    if (userId.isEmpty) {
      throw LaravelAuthException(
        'Could not determine user id. Include user.id or user.uid in the login JSON '
        '(or use email login so the app can fall back to email as id).',
      );
    }

    return LaravelLoginResult(
      token: token,
      userId: userId,
      email: resolvedEmail,
      name: name,
      loginUserMap: loginUserMap,
    );
  }

  static String _bodyPreview(String body) {
    final t = body.trim();
    if (t.length <= 120) return t.isEmpty ? '(empty)' : t;
    return '${t.substring(0, 120)}…';
  }

  static String? _extractToken(Map<String, dynamic> json) {
    String? pick(dynamic v) {
      if (v is String && v.isNotEmpty) return v;
      return null;
    }

    final direct = pick(json['token']) ??
        pick(json['access_token']) ??
        pick(json['plainTextToken']) ??
        pick(json['bearer_token']);
    if (direct != null) return direct;

    final data = json['data'];
    if (data is Map) {
      final m = Map<String, dynamic>.from(data);
      final inner = pick(m['token']) ??
          pick(m['access_token']) ??
          pick(m['plainTextToken']);
      if (inner != null) return inner;
    }

    final user = json['user'];
    if (user is Map) {
      final u = Map<String, dynamic>.from(user);
      final fromUser = pick(u['token']) ??
          pick(u['api_token']) ??
          pick(u['access_token']);
      if (fromUser != null) return fromUser;
    }

    return null;
  }

  static String _parseErrorBody(String body, int status) {
    try {
      final json = jsonDecode(body);
      if (json is Map) {
        final map = Map<String, dynamic>.from(json);
        final msg = map['message'];
        if (msg is String && msg.isNotEmpty) return msg;
        final errs = map['errors'];
        if (errs is Map) {
          final parts = <String>[];
          for (final e in errs.values) {
            if (e is List) {
              parts.addAll(e.map((x) => x.toString()));
            } else {
              parts.add(e.toString());
            }
          }
          if (parts.isNotEmpty) return parts.join(' ');
        }
      }
    } catch (_) {}
    final short = body.length > 160 ? '${body.substring(0, 160)}…' : body;
    return 'HTTP $status${short.isNotEmpty ? ': $short' : ''}';
  }
}
