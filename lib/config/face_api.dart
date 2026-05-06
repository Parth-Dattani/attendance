// Face / embedding API constants for Laravel (single source of truth).
//
// Mobile contract (relative to `{APP_URL}/api`):
// - POST client/employee-faces — register; omit embedding_model → mobile_tflite_v1
// - POST client/attendance/mark-with-face — mark; omit embedding_model → mobile_tflite_v1
//
// Native ML Kit + FaceNet TFLite must only use [kEmbeddingModelMobile] semantics.
// Do not send [kEmbeddingModelWeb] from any native capture flow.

/// Length of `embedding` arrays for both register and mark-with-face.
const int kFaceEmbeddingDim = 128;

/// Sent only when the server requires an explicit model id; prefer **omitting**
/// `embedding_model` in JSON so the API defaults to mobile FaceNet.
const String kEmbeddingModelMobile = 'mobile_tflite_v1';

/// Web portal (face-api.js). For documentation / server parity only — **never**
/// set `embedding_model` to this (or any `face-api…` value) from native capture flows.
const String kEmbeddingModelWeb = 'face-api-js-0.22';

/// Laravel may return this in `flutter_client.issue` on 404 from mark-with-face
/// when only web embeddings exist and native ML cannot match.
const String kFlutterClientIssueNativeMlCannotMatchWeb =
    'native_ml_embeddings_cannot_match_web_face_api_registration';

/// Laravel `POST …/attendance/mark-with-face` may return **422** with this `code`
/// when `employee_id` was sent but the matched face belongs to someone else.
const String kFaceEmployeeMismatchCode = 'FACE_EMPLOYEE_MISMATCH';
