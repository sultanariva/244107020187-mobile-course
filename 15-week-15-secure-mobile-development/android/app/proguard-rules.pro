# Aturan R8 untuk build rilis.
#
# Flutter mempertahankan kelas entry point sendiri; aturan di sini menutup
# bagian yang dipakai lewat refleksi oleh plugin Firebase dan secure storage.
# Obfuscation kode Dart ditangani flutter build --obfuscate, bukan R8.

-keep class io.flutter.** { *; }
-keep class com.google.firebase.** { *; }
-keep class androidx.security.crypto.** { *; }

# Fitur deferred components Flutter merujuk Play Core yang tidak dipakai aplikasi
# ini. Tanpa dontwarn, R8 menggagalkan build karena kelas itu tidak ada.
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.engine.deferredcomponents.**

# Jangan menulis log verbose pada build rilis: pesan yang dibuang R8 tidak
# bisa bocor lewat logcat.
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
}
