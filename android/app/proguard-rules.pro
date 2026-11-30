# Keep MainActivity & method channels
-keep class com.digitalapps.bonumkm.MainActivity { *; }

# Flutter embedding & plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Play Core optional missing classes under R8
-dontwarn com.google.android.play.core.**

# Sqflite
-keep class com.tekartik.sqflite.** { *; }

# ML Kit / Mobile Scanner JNI safety
-dontwarn com.google.mlkit.**
-keepclassmembers class * {
    @com.google.android.gms.common.annotation.KeepName *;
}
