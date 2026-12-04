import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/security/app_logger.dart';

void main() {
  test('logger yang dimatikan tidak menulis apa pun', () {
    final lines = <String>[];
    final logger = AppLogger(sink: lines.add, enabled: false);

    logger.info('assistant', 'mengirim permintaan');
    logger.error('assistant', Exception('gagal'));

    expect(lines, isEmpty);
  });

  test('baris log disamarkan sebelum sampai ke sink', () {
    final lines = <String>[];
    final logger = AppLogger(sink: lines.add, enabled: true);

    logger.info('assistant', 'Authorization: Bearer sk-live-abcdef123456');

    expect(lines, hasLength(1));
    expect(lines.single, contains('Bearer <redacted>'));
    expect(lines.single, isNot(contains('sk-live-abcdef123456')));
  });

  test('kesalahan dicatat dengan label ERROR dan pesan tersamarkan', () {
    final lines = <String>[];
    final logger = AppLogger(sink: lines.add, enabled: true);

    logger.error('assistant', Exception('api_key=rahasia123 ditolak'));

    expect(lines.single, contains('ERROR'));
    expect(lines.single, contains('api_key=<redacted>'));
    expect(lines.single, isNot(contains('rahasia123')));
  });
}
