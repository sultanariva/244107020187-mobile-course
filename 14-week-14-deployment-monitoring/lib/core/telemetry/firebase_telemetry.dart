import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'local_telemetry.dart';
import 'telemetry.dart';
import 'telemetry_event.dart';
import 'telemetry_sanitizer.dart';

/// Telemetry produksi: Firebase Analytics dan Firebase Crashlytics.
///
/// Setiap peristiwa dan kesalahan tetap disimpan di [buffer] (LocalTelemetry)
/// supaya halaman Pengaturan bisa menampilkan bukti bahwa jalur instrumen
/// berjalan, sementara salinan yang sama dikirim ke Firebase.
///
/// Penyaringan tetap dilakukan di sisi klien: parameter yang tidak ada di
/// [allowedTelemetryParams] tidak pernah dikirim, dan pesan kesalahan disensor
/// sebelum keluar dari perangkat.
class FirebaseTelemetry implements Telemetry {
  FirebaseTelemetry({LocalTelemetry? buffer})
    : _buffer = buffer ?? LocalTelemetry();

  final LocalTelemetry _buffer;

  /// Salinan lokal dari peristiwa yang juga dikirim ke Firebase.
  LocalTelemetry get buffer => _buffer;

  @override
  List<TelemetryEvent> get events => _buffer.events;

  @override
  List<TelemetryEvent> get errors => _buffer.errors;

  @override
  int get eventCount => _buffer.eventCount;

  @override
  int get errorCount => _buffer.errorCount;

  @override
  void clear() => _buffer.clear();

  @override
  void addListener(VoidCallback listener) => _buffer.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _buffer.removeListener(listener);

  @override
  void logEvent(String name, {Map<String, Object>? params}) {
    _buffer.logEvent(name, params: params);
    final safe = sanitizeTelemetryParams(params);
    unawaited(
      FirebaseAnalytics.instance
          .logEvent(name: name, parameters: safe)
          .catchError((Object error, StackTrace stack) {
            // Kegagalan pengiriman tidak boleh menjatuhkan aplikasi; cukup
            // tercatat di buffer sebagai kesalahan non-fatal.
            _buffer.recordError(error, stack);
          }),
    );
  }

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) {
    _buffer.recordError(error, stack, fatal: fatal);
    unawaited(
      FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        reason: scrubTelemetryMessage(error.toString()),
        fatal: fatal,
      ),
    );
  }
}
