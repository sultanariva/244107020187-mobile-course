import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/security/secure_key_value_store.dart';
import 'package:week5_offline_notes/core/security/secure_token_store.dart';

/// Penyimpanan in-memory yang meniru kontrak penyimpanan aman.
class InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  late InMemorySecureStore storage;
  late SecureTokenStore store;
  final now = DateTime.utc(2026, 12, 5, 10);

  setUp(() {
    storage = InMemorySecureStore();
    store = SecureTokenStore(storage);
  });

  test('menyimpan tiga slot terpisah dan membaca token yang berlaku', () async {
    await store.save(
      SessionTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        accessExpiresAt: now.add(const Duration(minutes: 5)),
      ),
    );

    expect(await store.readAccessToken(now: now), 'access-1');
    expect(await store.hasRefreshToken(), isTrue);
    expect(storage.values, contains(SecureTokenStore.expiryKey));
    expect(storage.values.keys, isNot(contains('shared_preferences')));
  });

  test('token kedaluwarsa dihapus, bukan dikembalikan', () async {
    await store.save(
      SessionTokens(
        accessToken: 'access-lama',
        refreshToken: 'refresh-lama',
        accessExpiresAt: now.subtract(const Duration(seconds: 1)),
      ),
    );

    expect(await store.readAccessToken(now: now), isNull);
    expect(storage.values, isEmpty);
    expect(await store.hasRefreshToken(), isFalse);
  });

  test('logout menghapus seluruh slot', () async {
    await store.save(
      SessionTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        accessExpiresAt: now.add(const Duration(minutes: 5)),
      ),
    );

    await store.clear();

    expect(storage.values, isEmpty);
    expect(await store.readAccessToken(now: now), isNull);
  });

  test('tanpa refresh token, sesi tidak bisa diperpanjang', () async {
    await storage.write(SecureTokenStore.accessKey, 'access-1');
    await storage.write(
      SecureTokenStore.expiryKey,
      now.add(const Duration(minutes: 5)).toIso8601String(),
    );

    expect(await store.readAccessToken(now: now), 'access-1');
    expect(await store.hasRefreshToken(), isFalse);
  });

  test(
    'tanggal kedaluwarsa yang tidak terbaca diperlakukan sebagai kedaluwarsa',
    () async {
      await storage.write(SecureTokenStore.accessKey, 'access-1');
      await storage.write(SecureTokenStore.refreshKey, 'refresh-1');
      await storage.write(SecureTokenStore.expiryKey, 'bukan tanggal');

      expect(await store.readAccessToken(now: now), isNull);
      expect(storage.values, isEmpty);
    },
  );
}
