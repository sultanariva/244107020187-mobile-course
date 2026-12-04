import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/security/secure_key_value_store.dart';
import 'package:week5_offline_notes/features/assistant/data/local/secure_ai_config_store.dart';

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
  test('API key ditulis ke penyimpanan aman, bukan preferensi biasa', () async {
    final storage = InMemorySecureStore();
    final store = SecureAiConfigStore(storage);

    await store.saveApiKey('  sk-live-rahasia  ');
    await store.saveBaseUrl(' https://api.example.ac.id/v1 ');

    expect(storage.values[SecureAiConfigStore.apiKeySlot], 'sk-live-rahasia');
    expect(
      storage.values[SecureAiConfigStore.baseUrlSlot],
      'https://api.example.ac.id/v1',
    );
    expect(await store.readApiKey(), 'sk-live-rahasia');
  });

  test('slot kosong terbaca sebagai null, bukan string kosong', () async {
    final store = SecureAiConfigStore(InMemorySecureStore());

    expect(await store.readApiKey(), isNull);
    expect(await store.readBaseUrl(), isNull);
  });
}
