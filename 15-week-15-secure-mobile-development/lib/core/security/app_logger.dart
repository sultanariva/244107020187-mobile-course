import 'package:flutter/foundation.dart';

import 'log_redactor.dart';

/// Satu pintu untuk log aplikasi.
///
/// Dua jaminan yang dipegang di sini: build release tidak menulis log sama
/// sekali (`kDebugMode`), dan setiap baris melewati [LogRedactor] sebelum
/// sampai ke sink. Pemanggil tidak perlu ingat menyamarkan data sendiri.
class AppLogger {
  AppLogger({
    void Function(String line)? sink,
    bool? enabled,
    LogRedactor? redactor,
  }) : _sink = sink ?? debugPrint,
       _enabled = enabled ?? kDebugMode,
       _redactor = redactor ?? LogRedactor();

  final void Function(String line) _sink;
  final bool _enabled;
  final LogRedactor _redactor;

  bool get isEnabled => _enabled;

  void info(String tag, String message) {
    if (!_enabled) return;
    _sink('[${_redactor.redact(tag)}] ${_redactor.redact(message)}');
  }

  void error(String tag, Object error, [StackTrace? stack]) {
    if (!_enabled) return;
    _sink('[${_redactor.redact(tag)}] ERROR ${_redactor.redact('$error')}');
  }
}

/// Instance yang dipakai kode aplikasi. Di test, buat instance sendiri dengan
/// sink buatan supaya isi baris bisa diperiksa.
final AppLogger appLogger = AppLogger();
