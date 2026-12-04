import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local_telemetry.dart';

/// Instance telemetry aplikasi.
///
/// `ref.keepAlive()` wajib: sejak Riverpod 3 provider di-dispose otomatis
/// begitu tidak ada listener, dan tanpa ini seluruh peristiwa hilang setiap
/// kali halaman Pengaturan ditutup.
final telemetryProvider = Provider<LocalTelemetry>((ref) {
  ref.keepAlive();
  return LocalTelemetry();
});
