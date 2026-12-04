import '../../../../core/security/secure_key_value_store.dart';
import '../../domain/repositories/assistant_repository.dart';

/// Menyimpan API key dan alamat endpoint AI di penyimpanan terenkripsi
/// (Android Keystore lewat flutter_secure_storage).
///
/// API key tidak pernah ditulis di kode sumber maupun di SharedPreferences
/// biasa, sehingga tidak ikut terbaca pada backup teks atau log.
class SecureAiConfigStore implements AiConfigRepository {
  SecureAiConfigStore([SecureKeyValueStore? store])
    : _store = store ?? const FlutterSecureKeyValueStore();

  final SecureKeyValueStore _store;

  static const String apiKeySlot = 'ai_api_key';
  static const String baseUrlSlot = 'ai_base_url';

  @override
  Future<String?> readApiKey() => _store.read(apiKeySlot);

  @override
  Future<void> saveApiKey(String apiKey) {
    return _store.write(apiKeySlot, apiKey.trim());
  }

  @override
  Future<String?> readBaseUrl() => _store.read(baseUrlSlot);

  @override
  Future<void> saveBaseUrl(String baseUrl) {
    return _store.write(baseUrlSlot, baseUrl.trim());
  }
}
