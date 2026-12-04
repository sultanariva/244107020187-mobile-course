/// Kontrak telemetry aplikasi.
///
/// Implementasi untuk rilis adalah `FirebaseTelemetry` (Analytics + Crashlytics).
/// `LocalTelemetry` dipakai saat Firebase belum tersedia, mis. di unit test.
library;

import 'package:flutter/foundation.dart';

import 'telemetry_event.dart';

/// Antarmuka yang dipakai seluruh lapisan presentasi.
///
/// Turunan [Listenable] dipakai agar ringkasan di halaman Pengaturan ikut
/// berubah saat ada peristiwa baru, tanpa perlu berpindah tab.
abstract interface class Telemetry implements Listenable {
  /// Mencatat satu peristiwa non-sensitif, mis. `screen_view`.
  void logEvent(String name, {Map<String, Object>? params});

  /// Mencatat kesalahan. [fatal] menandai kesalahan yang menghentikan alur.
  void recordError(Object error, StackTrace? stack, {bool fatal = false});

  /// Peristiwa yang tercatat pada sesi ini, terlama lebih dulu.
  List<TelemetryEvent> get events;

  /// Kesalahan yang tercatat pada sesi ini, terlama lebih dulu.
  List<TelemetryEvent> get errors;

  int get eventCount;
  int get errorCount;

  /// Mengosongkan riwayat lokal. Tidak menghapus data yang sudah terkirim.
  void clear();
}
