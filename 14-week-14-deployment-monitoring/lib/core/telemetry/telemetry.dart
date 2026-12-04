/// Kontrak telemetry aplikasi.
///
/// Implementasi nyata untuk rilis adalah Firebase Analytics + Crashlytics.
/// Di lingkungan tanpa akses Firebase, [LocalTelemetry] dipakai sebagai
/// pengganti: kontraknya sama, sehingga penggantian tidak menyentuh pemanggil.
abstract interface class Telemetry {
  /// Mencatat satu peristiwa non-sensitif, mis. `screen_view`.
  void logEvent(String name, {Map<String, Object>? params});

  /// Mencatat kesalahan. [fatal] menandai kesalahan yang menghentikan alur.
  void recordError(Object error, StackTrace? stack, {bool fatal = false});
}
