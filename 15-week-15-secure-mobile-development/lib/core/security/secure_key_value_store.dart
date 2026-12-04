import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Antarmuka kecil untuk penyimpanan rahasia.
///
/// Implementasi nyata memakai Keystore (Android) atau Keychain (iOS) lewat
/// `flutter_secure_storage`. Test memakai implementasi in-memory, sehingga
/// logika siklus hidup token bisa diuji tanpa perangkat.
abstract class SecureKeyValueStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

/// Implementasi yang menulis ke penyimpanan terenkripsi milik sistem operasi.
class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  const FlutterSecureKeyValueStore([
    this._storage = const FlutterSecureStorage(),
  ]);

  final FlutterSecureStorage _storage;

  /// Nilai yang tidak terbaca (Keystore di-reset, data dihapus pengguna)
  /// diperlakukan sebagai tidak ada. Aplikasi akan meminta kredensial lagi,
  /// bukan berhenti dengan galat yang tidak bisa ditindaklanjuti.
  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) {
    return _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) {
    return _storage.delete(key: key);
  }
}
