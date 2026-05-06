import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Resolves URLs from [API_BASE_URL] in `assets/env/app.env`.
///
/// With `API_BASE_URL=http://192.168.1.4:8000/api`:
/// - [clientPath] `'login'` → `.../api/client/login`
/// - [clientPath] `'user'` → `.../api/client/user` (current user, Bearer token)
/// - [clientPath] `'users'` → `.../api/client/users`
/// - [clientPath] `'employee-faces'` → `.../api/client/employee-faces` (POST register face)
/// - [clientPath] `'attendance/mark-with-face'` → mark attendance with face (POST)
class LaravelApiConfig {
  LaravelApiConfig._();

  static String get normalizedBase {
    return (dotenv.maybeGet('API_BASE_URL') ?? 'http://192.168.1.4:8000/api')
        .trim()
        .replaceAll(RegExp(r'/$'), '');
  }

  /// Optional full login URL (overrides [clientPath]('login')).
  static Uri? get loginUriOverride {
    final o = dotenv.maybeGet('API_LOGIN_URL')?.trim();
    if (o == null || o.isEmpty) return null;
    return Uri.parse(o);
  }

  /// Path under `client/`, e.g. `login`, `user`, `users`.
  static Uri clientPath(String segment) {
    final base = normalizedBase;
    final s = segment.replaceAll(RegExp(r'^/+'), '');
    if (base.endsWith('/client')) {
      return Uri.parse('$base/$s');
    }
    return Uri.parse('$base/client/$s');
  }

  /// Optional `MARK_WITH_FACE_THRESHOLD` (0.70–1.20 per server). Loosen if same person still gets 404.
  static double? get markWithFaceThreshold {
    final s = dotenv.maybeGet('MARK_WITH_FACE_THRESHOLD')?.trim();
    if (s == null || s.isEmpty) return null;
    final v = double.tryParse(s);
    if (v == null) return null;
    if (v < 0.7) return 0.7;
    if (v > 1.2) return 1.2;
    return v;
  }

  /// Set `MARK_WITH_FACE_DEBUG=1` to send `debug: true` on mark-with-face (server may log more detail).
  static bool get markWithFaceDebug =>
      dotenv.maybeGet('MARK_WITH_FACE_DEBUG')?.trim() == '1';

  /// Set `API_SEND_EMBEDDING_MODEL_MOBILE=1` to send `embedding_model: mobile_tflite_v1` on register + mark
  /// (helps backends that mis-default when the field is omitted).
  static bool get sendExplicitEmbeddingModelMobile =>
      dotenv.maybeGet('API_SEND_EMBEDDING_MODEL_MOBILE')?.trim() == '1';
}
