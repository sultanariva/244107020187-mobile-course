import 'package:flutter/foundation.dart';

import 'telemetry.dart';
import 'telemetry_event.dart';
import 'telemetry_sanitizer.dart';

/// Telemetry lokal: menampung peristiwa di memori perangkat, tanpa jaringan.
///
/// Dipakai karena akun Firebase/Play Console tidak tersedia. Perilaku yang
/// dijaga sama dengan yang dibutuhkan layanan monitoring:
///
/// - hanya parameter dalam [allowedParams] yang disimpan (daftar putih, bukan
///   daftar hitam, supaya parameter baru tidak bocor secara default);
/// - pesan kesalahan disensor dari email dan token panjang, lalu dipotong;
/// - riwayat dibatasi [maxEvents] peristiwa supaya memori tidak tumbuh.
///
/// Penggantian ke Firebase cukup membuat kelas lain yang mengimplementasikan
/// [Telemetry] dan mengganti isi `telemetryProvider`.
class LocalTelemetry extends ChangeNotifier implements Telemetry {
  LocalTelemetry({this.maxEvents = 50, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Batas jumlah peristiwa dan kesalahan yang disimpan.
  final int maxEvents;

  final DateTime Function() _clock;
  final List<TelemetryEvent> _events = [];
  final List<TelemetryEvent> _errors = [];

  /// Satu-satunya parameter yang boleh dikirim. Semua kunci lain dibuang.
  ///
  /// Nilainya hidup di [allowedTelemetryParams] supaya implementasi Firebase
  /// memakai daftar yang sama, bukan salinan terpisah yang bisa menyimpang.
  static const Set<String> allowedParams = allowedTelemetryParams;

  /// Peristiwa yang tercatat, terlama lebih dulu.
  @override
  List<TelemetryEvent> get events => List.unmodifiable(_events);

  /// Kesalahan yang tercatat, terlama lebih dulu.
  @override
  List<TelemetryEvent> get errors => List.unmodifiable(_errors);

  @override
  int get eventCount => _events.length;
  @override
  int get errorCount => _errors.length;

  /// Mengosongkan riwayat. Dipakai tombol "Kosongkan" di halaman Pengaturan.
  @override
  void clear() {
    _events.clear();
    _errors.clear();
    notifyListeners();
  }

  @override
  void logEvent(String name, {Map<String, Object>? params}) {
    _append(
      _events,
      TelemetryEvent(
        name: name,
        params: sanitizeTelemetryParams(params),
        at: _clock(),
      ),
    );
  }

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) {
    _append(
      _errors,
      TelemetryEvent(
        name: 'app_error',
        params: {
          'source': error.runtimeType.toString(),
          'result': scrubTelemetryMessage(error.toString()),
          if (fatal) 'count': 1,
        },
        at: _clock(),
      ),
    );
  }

  void _append(List<TelemetryEvent> target, TelemetryEvent event) {
    target.add(event);
    if (target.length > maxEvents) target.removeAt(0);
    notifyListeners();
  }
}
