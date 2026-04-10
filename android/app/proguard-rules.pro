# TensorFlow Lite — optional GPU delegate classes referenced by tflite_flutter;
# R8 otherwise reports missing org.tensorflow.lite.gpu.* at shrink time.
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options
-dontwarn org.tensorflow.lite.gpu.**
