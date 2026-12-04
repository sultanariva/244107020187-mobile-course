import 'secure_key_value_store.dart';

/// Pasangan token sesi beserta waktu kedaluwarsa access token.
class SessionTokens {
  const SessionTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;

  bool isExpired(DateTime now) => !now.isBefore(accessExpiresAt);

  @override
  String toString() => 'SessionTokens(expiresAt: $accessExpiresAt)';

  /// Sengaja tidak mencetak token: objek ini bisa tidak sengaja ikut ter-log
  /// saat kesalahan dilempar.
}

/// Menyimpan token sesi di penyimpanan aman dan mengurus masa berlakunya.
///
/// Aturan yang dipegang:
/// - access token berumur pendek, refresh token disimpan di slot terpisah;
/// - token yang sudah kedaluwarsa dihapus saat dibaca, bukan dikembalikan;
/// - seluruh token dihapus pada logout atau saat refresh gagal permanen.
class SecureTokenStore {
  SecureTokenStore(this._store);

  final SecureKeyValueStore _store;

  static const String accessKey = 'session.access_token';
  static const String refreshKey = 'session.refresh_token';
  static const String expiryKey = 'session.access_expiry';

  Future<void> save(SessionTokens tokens) async {
    await _store.write(accessKey, tokens.accessToken);
    await _store.write(refreshKey, tokens.refreshToken);
    await _store.write(
      expiryKey,
      tokens.accessExpiresAt.toUtc().toIso8601String(),
    );
  }

  /// Mengembalikan access token yang masih berlaku, atau `null`.
  ///
  /// Token kedaluwarsa dihapus sekaligus supaya tidak ada jalur yang memakai
  /// token basi hanya karena lupa memeriksa tanggal.
  Future<String?> readAccessToken({DateTime? now}) async {
    final token = (await _store.read(accessKey))?.trim();
    if (token == null || token.isEmpty) return null;

    final expiryText = await _store.read(expiryKey);
    final expiry = expiryText == null ? null : DateTime.tryParse(expiryText);
    if (expiry == null || (now ?? DateTime.now()).isAfter(expiry)) {
      await clear();
      return null;
    }
    return token;
  }

  Future<bool> hasRefreshToken() async {
    final refresh = (await _store.read(refreshKey))?.trim();
    return refresh != null && refresh.isNotEmpty;
  }

  /// Dipanggil pada logout, ganti pengguna, atau saat refresh token ditolak.
  Future<void> clear() async {
    await _store.delete(accessKey);
    await _store.delete(refreshKey);
    await _store.delete(expiryKey);
  }
}
