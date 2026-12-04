import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// TLS yang hanya memercayai certificate authority yang ikut dibangun.
///
/// [SecurityContext] dibuat dengan `withTrustedRoots: false`, jadi CA publik
/// bawaan sistem tidak diterima. Sertifikat palsu dari CA lain yang sah pun
/// gagal, dan `badCertificateCallback` selalu `false` sehingga tidak ada
/// jalur menerima sertifikat tak dikenal.
///
/// Pinning hanya berguna untuk server yang CA-nya kita kendalikan. Memin
/// domain pihak ketiga membuat aplikasi mati saat mereka merotasi sertifikat.
class PinnedTls {
  PinnedTls({required List<int> caPemBytes})
    : _caPemBytes = List<int>.unmodifiable(caPemBytes) {
    final context = SecurityContext(withTrustedRoots: false);
    // Melempar TlsException bila isinya bukan sertifikat sah. Gagal saat
    // start lebih baik daripada diam-diam kembali memakai CA sistem.
    context.setTrustedCertificatesBytes(_caPemBytes);
    _context = context;
  }

  final List<int> _caPemBytes;
  late final SecurityContext _context;

  SecurityContext get context => _context;

  List<int> get caPemBytes => _caPemBytes;

  HttpClient createHttpClient() {
    final client = HttpClient(context: _context);
    client.badCertificateCallback = (_, _, _) => false;
    return client;
  }

  /// Dio dengan adapter HTTP yang memakai konteks TLS terpin.
  Dio createDio() {
    return Dio()
      ..httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: createHttpClient,
      );
  }

  /// Sidik jari SHA-256 dari sertifikat berformat PEM.
  ///
  /// Dipakai untuk memeriksa sertifikat yang dipin sesuai dokumentasi, dan
  /// untuk membandingkan sertifikat server dengan daftar yang diizinkan.
  static String fingerprintOfPem(String pem) {
    final body = pem
        .replaceAll(RegExp(r'-----(BEGIN|END) CERTIFICATE-----'), '')
        .replaceAll(RegExp(r'\s'), '');
    return sha256.convert(base64.decode(body)).toString();
  }
}
