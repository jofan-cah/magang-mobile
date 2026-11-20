# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.**

# Keep annotations (Riverpod, json_serializable, etc.)
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes Exceptions

# Dio / OkHttp
-dontwarn okhttp3.**
-dontwarn okio.**
-keep class okhttp3.** { *; }
-keep class okio.** { *; }

# Google Play Services (geolocator)
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# image_picker / camera
-keep class androidx.camera.** { *; }
-dontwarn androidx.camera.**

# Firebase (FCM jika dipakai)
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**
