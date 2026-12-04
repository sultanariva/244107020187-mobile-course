/// Penyaring data telemetry, dipakai bersama oleh implementasi lokal dan Firebase.
///
/// Prinsipnya daftar putih, bukan daftar hitam: parameter yang tidak dikenal
/// dibuang, sehingga penambahan parameter baru di kode tidak otomatis mengirim
/// data ke layanan monitoring.
library;

/// Satu-satunya parameter yang boleh dikirim.
const Set<String> allowedTelemetryParams = {
  'route',
  'result',
  'length_bucket',
  'count',
  'source',
};

/// Membuang parameter di luar [allowedTelemetryParams] dan menormalkan nilai.
Map<String, Object> sanitizeTelemetryParams(Map<String, Object>? params) {
  if (params == null || params.isEmpty) return const {};
  final out = <String, Object>{};
  for (final entry in params.entries) {
    if (!allowedTelemetryParams.contains(entry.key)) continue;
    final value = entry.value;
    if (value is num) {
      out[entry.key] = value;
    } else if (value is bool) {
      out[entry.key] = value ? 1 : 0;
    } else {
      final text = value.toString();
      out[entry.key] = text.length <= 32 ? text : text.substring(0, 32);
    }
  }
  return out;
}

final RegExp _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+');
final RegExp _longToken = RegExp(r'[A-Za-z0-9_\-]{20,}');

/// Membuang pola yang berpotensi rahasia dari pesan kesalahan.
///
/// Dipakai sebelum pesan dikirim ke Crashlytics, bukan hanya sebelum disimpan,
/// supaya token dan email tidak pernah keluar dari perangkat.
String scrubTelemetryMessage(String input) {
  var out = input.replaceAll(_email, '<email>');
  out = out.replaceAll(_longToken, '<redacted>');
  if (out.length > 120) out = '${out.substring(0, 120)}...';
  return out;
}
