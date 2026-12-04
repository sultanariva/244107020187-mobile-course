import 'telemetry.dart';
import 'telemetry_event.dart';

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
class LocalTelemetry implements Telemetry {
  LocalTelemetry({this.maxEvents = 50, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Batas jumlah peristiwa dan kesalahan yang disimpan.
  final int maxEvents;

  final DateTime Function() _clock;
  final List<TelemetryEvent> _events = [];
  final List<TelemetryEvent> _errors = [];

  /// Satu-satunya parameter yang boleh dikirim. Semua kunci lain dibuang.
  ///
  /// Tidak ada kunci untuk judul catatan, isi catatan, kata kunci pencarian,
  /// email, atau API key. Kalau suatu saat dibutuhkan, tambahkan kunci yang
  /// sudah terbukti tidak sensitif.
  static const Set<String> allowedParams = {
    'route',
    'result',
    'length_bucket',
    'count',
    'source',
  };

  /// Peristiwa yang tercatat, terlama lebih dulu.
  List<TelemetryEvent> get events => List.unmodifiable(_events);

  /// Kesalahan yang tercatat, terlama lebih dulu.
  List<TelemetryEvent> get errors => List.unmodifiable(_errors);

  int get eventCount => _events.length;
  int get errorCount => _errors.length;

  /// Mengosongkan riwayat. Dipakai tombol "Kosongkan" di halaman Pengaturan.
  void clear() {
    _events.clear();
    _errors.clear();
  }

  @override
  void logEvent(String name, {Map<String, Object>? params}) {
    _append(
      _events,
      TelemetryEvent(name: name, params: _sanitize(params), at: _clock()),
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
          'result': _scrub(error.toString()),
          if (fatal) 'count': 1,
        },
        at: _clock(),
      ),
    );
  }

  void _append(List<TelemetryEvent> target, TelemetryEvent event) {
    target.add(event);
    if (target.length > maxEvents) target.removeAt(0);
  }

  Map<String, Object> _sanitize(Map<String, Object>? params) {
    if (params == null || params.isEmpty) return const {};
    final out = <String, Object>{};
    for (final entry in params.entries) {
      if (!allowedParams.contains(entry.key)) continue;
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

  static final RegExp _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+');
  static final RegExp _longToken = RegExp(r'[A-Za-z0-9_\-]{20,}');

  /// Membuang pola yang berpotensi rahasia dari pesan kesalahan.
  String _scrub(String input) {
    var out = input.replaceAll(_email, '<email>');
    out = out.replaceAll(_longToken, '<redacted>');
    if (out.length > 120) out = '${out.substring(0, 120)}...';
    return out;
  }
}
