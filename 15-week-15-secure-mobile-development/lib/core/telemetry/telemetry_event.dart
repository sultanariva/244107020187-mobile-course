/// Satu peristiwa telemetry yang siap dikirim ke layanan monitoring.
///
/// Objek ini sengaja hanya membawa nama peristiwa dan parameter yang sudah
/// disaring. Isi catatan, judul, kata kunci pencarian, dan API key tidak pernah
/// masuk ke sini.
class TelemetryEvent {
  const TelemetryEvent({
    required this.name,
    required this.params,
    required this.at,
  });

  /// Nama peristiwa, mis. `screen_view` atau `note_created`.
  final String name;

  /// Parameter yang sudah lolos daftar putih di [LocalTelemetry].
  final Map<String, Object> params;

  /// Waktu peristiwa tercatat di perangkat.
  final DateTime at;

  @override
  String toString() {
    final detail = params.isEmpty ? '' : ' $params';
    return '$name$detail';
  }
}
