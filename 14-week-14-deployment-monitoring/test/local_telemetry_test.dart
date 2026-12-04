import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/telemetry/local_telemetry.dart';

void main() {
  group('LocalTelemetry', () {
    test('mencatat peristiwa beserta waktu dan parameter yang diizinkan', () {
      final telemetry = LocalTelemetry(
        clock: () => DateTime.utc(2026, 12, 4, 10, 30),
      );

      telemetry.logEvent('screen_view', params: {'route': 'notes'});

      expect(telemetry.eventCount, 1);
      final event = telemetry.events.single;
      expect(event.name, 'screen_view');
      expect(event.params, {'route': 'notes'});
      expect(event.at, DateTime.utc(2026, 12, 4, 10, 30));
    });

    test('membuang parameter di luar daftar putih', () {
      final telemetry = LocalTelemetry();

      telemetry.logEvent(
        'note_created',
        params: {
          'result': 'ok',
          'length_bucket': 'short',
          'title': 'Rencana rahasia',
          'body': 'isi catatan',
          'apiKey': 'sk-rahasia',
          'email': 'toyami@example.com',
        },
      );

      expect(telemetry.events.single.params, {
        'result': 'ok',
        'length_bucket': 'short',
      });
      expect(telemetry.events.single.params.containsKey('title'), isFalse);
      expect(telemetry.events.single.params.containsKey('apiKey'), isFalse);
    });

    test('memotong nilai teks yang panjang menjadi 32 karakter', () {
      final telemetry = LocalTelemetry();

      telemetry.logEvent(
        'screen_view',
        params: {'route': 'rute-yang-sangat-panjang-sekali-melebihi-batas'},
      );

      final value = telemetry.events.single.params['route'] as String;
      expect(value.length, 32);
    });

    test('menyensor email dan token pada laporan kesalahan', () {
      final telemetry = LocalTelemetry();

      telemetry.recordError(
        StateError(
          'gagal menghubungi budi@example.com dengan token '
          'abcdefghijklmnopqrstuvwxyz123456',
        ),
        StackTrace.current,
      );

      final params = telemetry.errors.single.params;
      final message = params['result'] as String;
      expect(message, contains('<email>'));
      expect(message, contains('<redacted>'));
      expect(message, isNot(contains('budi@example.com')));
      expect(message, isNot(contains('abcdefghijklmnopqrstuvwxyz123456')));
      expect(params['source'], 'StateError');
    });

    test('membatasi riwayat pada maxEvents dan membuang yang terlama', () {
      final telemetry = LocalTelemetry(maxEvents: 3);

      for (var i = 0; i < 5; i++) {
        telemetry.logEvent('screen_view', params: {'count': i});
      }

      expect(telemetry.eventCount, 3);
      expect(telemetry.events.map((e) => e.params['count']), [2, 3, 4]);
    });

    test('clear mengosongkan peristiwa dan laporan kesalahan', () {
      final telemetry = LocalTelemetry();
      telemetry.logEvent('screen_view', params: {'route': 'notes'});
      telemetry.recordError(StateError('gagal'), StackTrace.current);

      telemetry.clear();

      expect(telemetry.eventCount, 0);
      expect(telemetry.errorCount, 0);
    });

    test('peristiwa tanpa parameter tetap tercatat', () {
      final telemetry = LocalTelemetry();

      telemetry.logEvent('app_open');

      expect(telemetry.events.single.name, 'app_open');
      expect(telemetry.events.single.params, isEmpty);
    });
  });
}
