import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_telemetry.dart';
import 'local_telemetry.dart';
import 'telemetry.dart';

/// Instance telemetry aplikasi.
///
/// Memilih implementasi berdasarkan kesiapan Firebase: bila `Firebase.initializeApp`
/// belum dipanggil (unit test, atau build tanpa `google-services.json`), yang
/// dipakai adalah [LocalTelemetry] sehingga tidak ada pemanggilan channel platform.
///
/// `ref.keepAlive()` wajib: sejak Riverpod 3 provider di-dispose otomatis
/// begitu tidak ada listener, dan tanpa ini seluruh peristiwa hilang setiap
/// kali halaman Pengaturan ditutup.
final telemetryProvider = Provider<Telemetry>((ref) {
  ref.keepAlive();
  if (Firebase.apps.isEmpty) return LocalTelemetry();
  return FirebaseTelemetry();
});
