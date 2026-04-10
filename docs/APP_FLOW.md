# Attendance App — Application Flow (Documentation)

**સંક્ષિપ્ત:** આ ડોક્યુમેન્ટમાં લૉગિનથી લઈને ફેસ વાળી હાજરી સુધીના સ્ક્રીન ફ્લો, ડેટા, અને ટેક્નિકલ પાઇપલાઇન સમજાવેલી છે.

---

## 1. High-level architecture

```mermaid
flowchart TB
  subgraph client [Flutter app]
    UI[Screens / GetX routes]
    ML[Google ML Kit Face Detection]
    TF[FaceNet TFLite embeddings]
    CL[Cloudinary upload]
  end

  subgraph backend [Backend services]
    FA[Firebase Auth]
    FS[(Cloud Firestore)]
  end

  UI --> FA
  UI --> FS
  UI --> ML
  UI --> TF
  UI --> CL
  CL --> UI
  FS --> UI
```

---

## 2. Screen map & navigation (GetX routes)

| Route constant | Screen | Purpose |
|----------------|--------|---------|
| `SplashScreen.pageId` | Splash | Cold start, session / prefs check |
| `LoginScreen.pageId` | Login | Email/password → Firebase Auth |
| `RegisterScreen.pageId` | Register | New user signup (if enabled in app) |
| `HomeScreen.pageId` | Home | Main hub after login |
| `AttendanceScreen.pageId` | Attendance | List records, check-in / check-out entry points |
| `AttendanceDetailScreen` | Attendance detail | Pushed from list: save attendance with location + optional face |
| `RegisterFaceScreen.pageId` | Register face | Capture face, Cloudinary + `faceEmbedding` in Firestore |
| `FaceCaptureScreen` | Face capture | Modal route: liveness (blink) → still capture |

```mermaid
flowchart LR
  Splash --> Login
  Splash --> Home
  Login --> Home
  Register --> Login
  Home --> Attendance
  Attendance --> Detail[Attendance detail]
  Home --> RegFace[Register face]
  Drawer[Drawer menu] --> Home
  Drawer --> Attendance
  Drawer --> RegFace
  Detail --> FaceCap[Face capture screen]
  RegFace --> FaceCap
```

---

## 3. User roles (conceptual)

- **Admin** — typically broader access (per Firestore rules / app logic); drawer may differ.
- **Employee** — attendance with **mandatory face** flow (no “normal without photo” bypass when configured).

Role is read from Firestore `users/{uid}.role`.

---

## 4. Employee attendance flow (check-in / check-out)

```mermaid
sequenceDiagram
  participant U as User
  participant AD as Attendance detail
  participant FC as Face capture
  participant ML as ML Kit
  participant FM as FaceMatchService TFLite
  participant FS as Firestore
  participant CL as Cloudinary

  U->>AD: Open check-in or check-out
  U->>AD: Fill details, optional location permission
  U->>FC: Open camera (front preferred)
  FC->>ML: Live frames — eye open probabilities
  Note over FC,ML: Liveness: open → blink → open again
  U->>FC: Capture still JPEG
  FC->>ML: Validate single face + eyes open
  FC-->>AD: Return XFile
  AD->>FS: Read users/{uid} faceEmbedding + registeredFaceUrl
  AD->>FM: Embedding from capture vs stored embedding or URL
  alt Match OK
    AD->>CL: Upload attendance photo
    AD->>FS: Write attendance + image URLs / flags
    AD-->>U: Success, pop screen
  else Match fail
    AD-->>U: Snackbar: face mismatch
  end
```

**Location:** If office geofence is enforced (`isAutoTime` / radius), GPS must place the user inside the configured office radius before save.

---

## 5. Register face flow

1. User opens **☰ → Register face** (`RegisterFaceScreen`).
2. Navigates to **`FaceCaptureScreen`** (same liveness + capture as attendance).
3. Image uploads to **Cloudinary** → URL stored as `registeredFaceUrl`.
4. **FaceNet** runs on device → **128 floats** stored as `faceEmbedding` on `users/{uid}`.
5. `faceRegisteredAt` server timestamp updated.

**Why both URL and embedding?**  
- URL: human-visible reference / audit.  
- Embedding: fast, consistent **1:1 match** at attendance (Euclidean distance on L2-normalized vectors, threshold in code).

---

## 6. Face verification logic (summary)

| Step | Component | What it checks |
|------|-----------|----------------|
| Liveness | ML Kit classification | `leftEyeOpenProbability` / `rightEyeOpenProbability` — blink sequence |
| Detection | ML Kit on still image | Exactly one face; optional head pose limits in matcher |
| Identity | `FaceMatchService` + `facenet.tflite` | 128-D embedding; compare to Firestore `faceEmbedding` (or legacy: URL → download → embed both) |
| Match rule | Config constant | L2 distance **&lt; `embeddingMatchMaxL2Distance`** (e.g. 0.4) after normalizing vectors |

**Model file:** `assets/models/facenet.tflite` (must be present in the app bundle).

---

## 7. Firestore data (relevant fields)

### `users/{uid}`

| Field | Type | Purpose |
|-------|------|---------|
| `uid`, `email`, `name`, `role` | various | Profile & authorization |
| `registeredFaceUrl` | string | Cloudinary image URL |
| `faceEmbedding` | array of numbers (128) | Registered FaceNet embedding |
| `faceRegisteredAt` | timestamp | Last registration time |

### `attendance/{docId}`

| Field | Type | Purpose |
|-------|------|---------|
| `uid` | string | Owner (must match auth for rules) |
| `name`, `clockInTime`, `clockOutTime`, `totalHours` | various | Attendance record |
| `latitude`, `longitude`, `locationVerified` | various | Geolocation |
| `faceImageUrl`, `checkOutFaceImageUrl` | string? | Cloudinary URLs when face capture used |
| `faceAttendanceVerified`, `faceCheckOutVerified` | bool? | Face pipeline succeeded |
| `captureMode`, `captureModeCheckout` | string | e.g. `image` for employees |

Office settings often live under `settings/*` (public read per rules — confirm in app code).

---

## 8. Security notes (for implementers)

- **Client-only** face match can be bypassed by a modified app; production-grade assurance needs **server-side** or **Cloud Functions** verification for high-risk deployments.
- **Liveness** via blink reduces static photo replay; it does not stop all spoofing (video replay, deepfakes).
- Keep **`firestore.rules`** aligned so users cannot overwrite others’ `uid` / `role` / `email`.

---

## 9. Related source files (quick index)

| Area | Files |
|------|--------|
| Routes | `lib/routs.dart` |
| Face capture + blink | `lib/screen/face_capture_screen.dart`, `lib/utils/mlkit_camera_image.dart` |
| Matching / embeddings | `lib/service/face_match_service.dart` |
| Register face | `lib/screen/register_face_screen.dart` |
| Attendance save + face gate | `lib/screen/attendance_detail_screen.dart` |
| Cloudinary | `lib/service/cloudinary_upload_service.dart`, `lib/constant/cloudinary_config.dart` |
| Rules | `firestore.rules` |
| Model | `assets/models/facenet.tflite`, `assets/models/README.txt` |

---

*Generated for the Attendance / `connect_now` Flutter project. Update this file when flows or Firestore schema change.*
