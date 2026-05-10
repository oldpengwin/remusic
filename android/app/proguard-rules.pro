# ── ReMusic ProGuard Rules ────────────────────────────────────────────────────
# Applied only on release builds (minifyEnabled true in build.gradle).
# Keeps classes that are accessed via reflection or JNI so release builds
# do not crash from over-aggressive shrinking.

# ── Flutter ───────────────────────────────────────────────────────────────────
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# ── Google Mobile Ads (AdMob) ─────────────────────────────────────────────────
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-dontwarn com.google.android.gms.ads.**

# ── Google Play Billing (in_app_purchase) ─────────────────────────────────────
-keep class com.android.billingclient.** { *; }
-dontwarn com.android.billingclient.**

# ── SQLite (sqflite) ──────────────────────────────────────────────────────────
-keep class io.flutter.plugins.sqflite.** { *; }

# ── Secure storage (flutter_secure_storage) ───────────────────────────────────
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# ── Local notifications (flutter_local_notifications) ────────────────────────
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# ── Connectivity plus ─────────────────────────────────────────────────────────
-keep class dev.fluttercommunity.plus.connectivity.** { *; }

# ── just_audio ────────────────────────────────────────────────────────────────
-keep class com.ryanheise.just_audio.** { *; }
-dontwarn com.ryanheise.just_audio.**

# ── Vibration ─────────────────────────────────────────────────────────────────
-keep class xyz.justsoft.flutter_vibration.** { *; }

# ── app_links (deep links) ────────────────────────────────────────────────────
-keep class com.llfbandit.app_links.** { *; }

# ── Kotlin coroutines ─────────────────────────────────────────────────────────
-dontwarn kotlinx.coroutines.**
-keep class kotlinx.coroutines.** { *; }

# ── OkHttp / Retrofit (used by Dio internally) ────────────────────────────────
-dontwarn okhttp3.**
-dontwarn okio.**
-keep class okhttp3.** { *; }
-keep class okio.** { *; }

# ── General Android ───────────────────────────────────────────────────────────
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# ── Prevent stripping of Parcelable implementations ──────────────────────────
-keepclassmembers class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator CREATOR;
}

# ── Keep BuildConfig ──────────────────────────────────────────────────────────
-keep class com.remusic.app.BuildConfig { *; }