/// Penyamaran nilai sensitif sebelum teks keluar dari perangkat lewat log.
///
/// Pola yang disamarkan sengaja sempit: hanya bentuk yang memang kredensial
/// (header Authorization, pasangan kunci=nilai, token panjang, email). Pesan
/// biasa tetap utuh supaya log masih berguna saat menelusuri kesalahan.
class LogRedactor {
  LogRedactor({this.maxLength = 200});

  /// Batas panjang keluaran. Log yang panjangnya tak terbatas bisa memuat
  /// payload utuh, dan itu sendiri masalah privasi.
  final int maxLength;

  static final RegExp _bearer = RegExp(r'(Bearer\s+)\S+', caseSensitive: false);

  static final RegExp _credentialPair = RegExp(
    r'''((?:api[_-]?key|access[_-]?token|refresh[_-]?token|token|password|passwd|secret|signature|sig)\s*[=:]\s*)("[^"]*"|'[^']*'|[^\s,&;]+)''',
    caseSensitive: false,
  );

  static final RegExp _email = RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+');

  /// String acak panjang: kunci API, JWT, atau hash. Huruf biasa jarang
  /// mencapai 32 karakter tanpa spasi, jadi aturan ini aman untuk prosa.
  static final RegExp _opaqueToken = RegExp(r'[A-Za-z0-9_\-]{32,}');

  String redact(String input) {
    var out = input.replaceAllMapped(_bearer, (m) => '${m[1]}<redacted>');
    out = out.replaceAllMapped(_credentialPair, (m) => '${m[1]}<redacted>');
    out = out.replaceAll(_email, '<email>');
    out = out.replaceAll(_opaqueToken, '<redacted>');
    if (out.length > maxLength) {
      out = '${out.substring(0, maxLength)}...';
    }
    return out;
  }
}
