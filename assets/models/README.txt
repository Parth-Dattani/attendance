Face verification model (required for attendance face match):

  assets/models/facenet.tflite

The app uses FaceNet-style 160×160 input → 128-d embedding (TFLite) so different
people are not accepted on each other's accounts.

If the file is missing, download a compatible FaceNet `.tflite` (e.g. from the
FaceRecognition_With_FaceNet_Android sample on GitHub) into this folder, then
run `flutter pub get` and rebuild.

On "Register face", the app saves `faceEmbedding` (128 numbers) to Firestore and
uses ML Kit blink liveness before capture. Attendance compares live embedding to
stored embedding with L2 distance < 0.4 (after normalizing vectors).

Do not commit very large binaries if your Git host limits file size; use Git LFS
or CI asset download instead.
