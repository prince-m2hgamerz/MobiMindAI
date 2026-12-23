# MobiMind AI — R8 / ProGuard rules for release builds.
#
# The Dart code is compiled AOT by Flutter and is not affected by R8. These
# rules only cover the Java/Kotlin layer: the Flutter embedding, plugins
# (Firebase, Drift/sqlite3, secure storage, share_plus, url_launcher) and the
# small MethodChannel bridge in MainActivity.kt.

# Keep generic signatures, annotations and inner-class metadata that Firebase
# and Play Services rely on for serialization and reflection.
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod

# Kotlin metadata is read reflectively by some Play Services / Firebase code.
-keep class kotlin.Metadata { *; }
-keep class kotlin.coroutines.Continuation { *; }

# Flutter embedding and the app's MethodChannel bridge.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class in.m2hwebsolution.mobimind.MainActivity { *; }

# Google Play Services / Firebase Auth / Firestore.
-keep class com.google.android.gms.** { *; }
-keep class com.google.firebase.** { *; }
-keep class com.google.android.recaptcha.** { *; }
-dontwarn com.google.android.gms.**
-dontwarn com.google.firebase.**
-dontwarn com.google.android.recaptcha.**

# Tink (used by Firebase Auth for token handling).
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**

# Android Credential Manager & Google Identity (google_sign_in v7).
-keep class androidx.credentials.** { *; }
-dontwarn androidx.credentials.**
-keep class com.google.android.libraries.identity.googleid.** { *; }
-dontwarn com.google.android.libraries.identity.googleid.**

# Optional Conscrypt / BouncyCastle providers referenced by Play Services.
-dontwarn org.conscrypt.**
-dontwarn org.bouncycastle.**
-dontwarn org.openjsse.**

# The Flutter embedding references Play Core deferred-component classes for
# split AAB feature installs. MobiMind does not use deferred components
# (models are downloaded at runtime by the app), so the Play Core library is
# intentionally not bundled and R8 can safely ignore those references.
-dontwarn com.google.android.play.core.**

# sqlite3 / Drift native bindings and secure storage use JNI callbacks.
-keep class com.sqlite3.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# Keep annotations used by kotlinx.serialization / JSON reflection if present.
-keepclassmembers class * {
    @com.google.firebase.firestore.PropertyName <fields>;
}
