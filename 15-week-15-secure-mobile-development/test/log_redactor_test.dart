import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/security/log_redactor.dart';

void main() {
  final redactor = LogRedactor();

  test('header Authorization disamarkan, skemanya tetap terbaca', () {
    final out = redactor.redact(
      'Authorization: Bearer sk-live-9f8a7b6c5d4e3f2a1b0c',
    );
    expect(out, contains('Bearer <redacted>'));
    expect(out, isNot(contains('9f8a7b6c5d4e3f2a1b0c')));
  });

  test('pasangan kunci=nilai disamarkan tanpa menghapus nama kuncinya', () {
    final out = redactor.redact('POST /v1?api_key=rahasia123&model=x');
    expect(out, contains('api_key=<redacted>'));
    expect(out, isNot(contains('rahasia123')));
    expect(out, contains('model=x'));
  });

  test('email di pesan kesalahan disamarkan', () {
    final out = redactor.redact('Login gagal untuk toyami@example.com');
    expect(out, contains('<email>'));
    expect(out, isNot(contains('toyami@example.com')));
  });

  test('token panjang tanpa label disamarkan', () {
    const token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9abcdefghijklmn';
    final out = redactor.redact('Mengirim $token ke server');
    expect(out, contains('<redacted>'));
    expect(out, isNot(contains(token)));
  });

  test('pesan biasa tidak diubah', () {
    const message = 'Gagal memuat catatan (HTTP 500).';
    expect(redactor.redact(message), message);
  });

  test('keluaran dibatasi panjangnya', () {
    final out = LogRedactor(maxLength: 20).redact('catatan ' * 100);
    expect(out.length, 23);
    expect(out, endsWith('...'));
  });
}
