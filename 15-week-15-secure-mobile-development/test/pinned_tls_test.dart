import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/security/pinned_tls.dart';

/// Uji negatif pinning dengan server TLS sungguhan di loopback.
///
/// Sertifikat di `test/fixtures/tls/` adalah material uji, bukan kredensial
/// produksi: CA A menandatangani sertifikat server, CA B sengaja berbeda.
void main() {
  late HttpServer server;

  setUpAll(() async {
    final context = SecurityContext()
      ..useCertificateChain('test/fixtures/tls/server_a.pem')
      ..usePrivateKey('test/fixtures/tls/server_a.key');
    server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      context,
    );
    server.listen((request) async {
      request.response.write('ok');
      await request.response.close();
    });
  });

  tearDownAll(() async {
    await server.close(force: true);
  });

  PinnedTls pinnedTo(String caFile) {
    return PinnedTls(
      caPemBytes: File('test/fixtures/tls/$caFile').readAsBytesSync(),
    );
  }

  Future<String> fetch(PinnedTls tls) async {
    final client = tls.createHttpClient();
    try {
      final request = await client.getUrl(
        Uri.parse('https://127.0.0.1:${server.port}/'),
      );
      final response = await request.close();
      return await response.transform(utf8.decoder).join();
    } finally {
      client.close(force: true);
    }
  }

  test('sertifikat dari CA yang dipin diterima', () async {
    expect(await fetch(pinnedTo('ca_a.pem')), 'ok');
  });

  test('sertifikat dari CA lain ditolak meski sah', () async {
    await expectLater(
      fetch(pinnedTo('ca_b.pem')),
      throwsA(isA<HandshakeException>()),
    );
  });

  test(
    'isi CA yang bukan sertifikat membuat konfigurasi gagal, bukan longgar',
    () {
      expect(
        () => PinnedTls(caPemBytes: utf8.encode('bukan sertifikat')),
        throwsA(isA<TlsException>()),
      );
    },
  );

  test('sidik jari SHA-256 dari berkas PEM berbentuk 64 heksadesimal', () {
    final a = PinnedTls.fingerprintOfPem(
      File('test/fixtures/tls/ca_a.pem').readAsStringSync(),
    );
    final b = PinnedTls.fingerprintOfPem(
      File('test/fixtures/tls/ca_b.pem').readAsStringSync(),
    );

    expect(a, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(a, isNot(b));
  });
}
