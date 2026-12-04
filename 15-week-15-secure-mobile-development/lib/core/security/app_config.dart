/// Konfigurasi build yang bukan rahasia.
///
/// Nilai di sini masuk ke binary lewat `--dart-define`, jadi hanya untuk
/// alamat endpoint dan saklar fitur. API key tidak boleh ada di sini: apa pun
/// yang dikompilasi ke aplikasi dapat dibaca dari APK.
class AppConfig {
  const AppConfig._();

  /// Alamat dasar layanan AI. Bisa diganti per environment tanpa mengubah kode:
  /// `flutter build appbundle --release --dart-define=API_BASE_URL=...`
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.inferhub.dev/v1',
  );

  /// Nama aset CA yang dipin. Kosong berarti pinning tidak diaktifkan.
  static const String pinnedCaAsset = String.fromEnvironment('PINNED_CA_ASSET');
}
