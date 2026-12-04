# Laporan Tugas Minggu 15 | Secure Mobile Development

- **Nama Mahasiswa**: Sultan Nashira Ariva
- **NIM**: 244107020187
- **Tautan Repositori**: [244107020187-mobile-course](https://github.com/sultanariva/244107020187-mobile-course)
- **Status**: ✅

---

## 1. Tujuan

Meninjau keamanan aplikasi catatan offline secara sistematis terhadap OWASP Mobile
Top 10 2024, memperbaiki temuan berprioritas tinggi di kode dan konfigurasi build,
lalu membuktikan perbaikan itu bekerja lewat uji negatif dan pemeriksaan APK rilis.
Fokus penilaian bukan pada daftar centang, melainkan pada hubungan antara aset,
ancaman, kontrol, dan bukti.

---

## 2. Ringkasan hasil

| Butir | Nilai |
| --- | --- |
| Aplikasi | `com.example.week5_offline_notes` versi `1.4.0+5` |
| APK rilis (obfuscated) | 52.047.506 byte, 49,6 MiB |
| SHA-256 APK | `d38df1aea7acb342c9ea38020eb186e1e6c03805d74e21db4bfd262eaf0c4fba` |
| Tanda tangan | upload key lokal, `CN=Toyami Nekochi, OU=Mobile Course, O=Polinema, L=Malang, ST=Jawa Timur, C=ID` |
| SHA-256 sertifikat | `29:DD:89:1A:2C:C9:27:E6:20:67:62:D4:0E:3B:5C:18:ED:50:4B:D6:A6:F3:B5:58:CE:B3:59:A3:1E:4C:56:73` |
| Simbol debug terpisah | 3 berkas, 2,4 MB dan 2,8 MB per ABI |
| Analisis statis | `No issues found! (ran in 8.4s)` |
| Format | `Formatted 74 files (0 changed)` |
| Test | 95 test lulus (75 test lama + 20 test baru) |
| Temuan review | 11 temuan, 8 diperbaiki, 1 disiapkan, 2 diterima dengan catatan |
| Perangkat uji | emulator `Toyami_Phone`, Android 17 (API 37), `x86_64` |
| Risiko sisa tertinggi | skor 4 (R2, R3, R4), tertulis di `docs/risk-register.md` |

![Manifest APK rilis](screenshots/03_manifest_rilis.png)

---

## 3. Lingkup dan metode

Kode yang diubah berada di project nyata `week5_offline_notes` dan disalin ke folder
ini. Yang diperiksa: penyimpanan lokal dan penyimpanan aman, penanganan secrets,
komunikasi jaringan, konfigurasi build, manifest dan izin, serta jalur log dan
telemetry.

Urutan kerja:

1. Membaca manifest, `network_security_config.xml`, dan `build.gradle.kts` sebelum
   menulis kode, supaya temuan berdasarkan isi berkas, bukan dugaan.
2. Menyisir kode dengan pencarian berangka: `print(`, `debugPrint`,
   `SharedPreferences`, `http://`, `badCertificateCallback`.
3. Menerapkan perbaikan satu per satu, masing-masing dengan test yang menjaga.
4. Menjalankan gerbang mesin: `flutter analyze`, `dart format`, `flutter test`.
5. Membangun APK rilis terobfuskasi, lalu memeriksa isinya dengan `aapt2` dan
   `apksigner`. Klaim di laporan ini berasal dari keluaran alat itu.

---

## 4. Pemetaan OWASP Mobile Top 10 dan threat model

Threat model lengkap ada di [`docs/threat-model.md`](docs/threat-model.md). Ringkasnya:

| Aset | Tingkat | Jalur serangan utama |
| --- | --- | --- |
| API key provider AI | Terbatas | Perangkat root, log, telemetry, MITM |
| Isi catatan (`offline_notes.db`) | Konfidensial | Backup ADB, sandbox yang terbaca |
| Riwayat percakapan asisten | Konfidensial | Log, tangkapan layar |
| Binary rilis | Internal | Pembongkaran APK |

| Kode | Risiko | Kondisi awal | Kondisi sekarang |
| --- | --- | --- | --- |
| M1 | Improper Credential Usage | API key sudah di secure storage, tetapi tanpa abstraksi dan tanpa aturan siklus hidup | Satu pintu `SecureKeyValueStore`, ada `SecureTokenStore` untuk token sesi |
| M2 | Supply Chain | 25 paket terkunci versi lama | Dicatat sebagai R4, `crypto` dipromosikan jadi dependensi langsung |
| M3 | Auth/Authorization | Tidak ada akun; otorisasi di provider | Tidak berubah, tidak ada sesi lokal |
| M4 | Input Validation | Base URL pengguna tidak divalidasi skema | Terbuka (R2), cleartext ditolak konfigurasi jaringan |
| M5 | Insecure Communication | Cleartext `10.0.2.2` dan `127.0.0.1` ikut ke rilis | Pengecualian hanya di build debug; pinning siap dipakai |
| M6 | Privacy | Log tidak disaring, izin Advertising ID ikut | Redaksi log + izin iklan dibuang |
| M7 | Binary Protections | Tanpa minify dan tanpa obfuscation | R8 minify/shrink + `--obfuscate` + simbol terpisah |
| M8 | Misconfiguration | `allowBackup` bawaan `true` | `allowBackup=false`, `usesCleartextTraffic=false` |
| M9 | Insecure Storage | API key aman, basis data teks biasa | Basis data tetap teks biasa, diterima sebagai R3 |
| M10 | Cryptography | Tidak ada kriptografi kustom | Tetap, hanya primitif platform |

---

## 5. Penyimpanan aman dan siklus hidup token

### 5.1 API key tetap di Keystore, sekarang lewat satu antarmuka

`SecureAiConfigStore` tidak lagi memegang `FlutterSecureStorage` langsung. Ia
bergantung pada antarmuka kecil yang bisa diimplementasikan ulang untuk test:

```dart
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}
```

Manfaatnya bukan kosmetik: tidak ada jalur yang bisa menulis API key ke
`SharedPreferences`, dan perilaku penyimpanan bisa diuji tanpa perangkat.

### 5.2 Bukti di perangkat

Build debug `1.4.0` dipasang di emulator, API key uji dimasukkan lewat halaman
Pengaturan, lalu isi sandbox dibaca dengan `run-as`:

```
$ adb shell run-as com.example.week5_offline_notes cat shared_prefs/FlutterSharedPreferences.xml
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <string name="flutter.last_opened_at">2026-12-05T01:37:50.715952</string>
</map>

$ adb shell run-as com.example.week5_offline_notes grep -rl "sk-live-uji" .
exit=1
```

`FlutterSharedPreferences.xml` hanya memuat satu penanda waktu. Pencarian teks polos
API key di seluruh direktori aplikasi tidak menemukan apa pun (exit 1). Nilainya ada
di `shared_prefs/FlutterSecureStorage.xml` dalam bentuk tersandi dan kuncinya dijaga
Keystore.

![Halaman Pengaturan](screenshots/01_halaman_pengaturan.png)
![Bukti secure storage](screenshots/02_bukti_secure_storage.png)

### 5.3 Token sesi punya siklus hidup

Aplikasi belum punya autentikasi, tetapi menambahkan token tanpa aturan kedaluwarsa
adalah utang yang mahal. `SecureTokenStore` menyimpan tiga slot terpisah
(access, refresh, waktu kedaluwarsa) dan menghapus token yang sudah lewat masa
berlakunya saat dibaca. Tanggal yang tidak terbaca diperlakukan sebagai kedaluwarsa,
bukan sebagai alasan membiarkan token dipakai.

| Skenario | Perilaku yang dibuktikan | Test |
| --- | --- | --- |
| Token masih berlaku | Dikembalikan | `secure_token_store_test.dart` |
| Token kedaluwarsa | Tiga slot dihapus | sama |
| Tanggal rusak | Dianggap kedaluwarsa | sama |
| Logout | Semua slot bersih | sama |
| Refresh token hilang | Sesi tidak bisa diperpanjang | sama |

---

## 6. Secrets dan konfigurasi

Aturan yang dipakai: API key tidak pernah masuk kode, `.env`, atau `--dart-define`
karena semuanya ikut terbaca dari binary. `--dart-define` hanya untuk alamat
endpoint.

```dart
static const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://api.inferhub.dev/v1',
);
```

| Pemeriksaan | Hasil |
| --- | --- |
| Alamat endpoint tertanam di kode fitur | `0 hasil` setelah refactor, hanya `defaultValue` di `app_config.dart` |
| API key di kode atau riwayat commit | Tidak ada; key hanya dimasukkan pengguna dan disimpan di secure storage |
| Keystore dan `key.properties` | Di luar repo, ditutup `.gitignore` (`**/*.jks`, `**/android/key.properties`) |

---

## 7. Komunikasi, TLS, dan certificate pinning

Konfigurasi rilis tidak lagi membuka cleartext ke mana pun:

```xml
<network-security-config>
    <base-config cleartextTrafficPermitted="false" />
</network-security-config>
```

Pengecualian `10.0.2.2` dan `127.0.0.1` dipindah ke
`android/app/src/debug/res/xml/network_security_config.xml`, sehingga hanya ada di
build debug. Perintah `aapt2 dump xmltree --file res/8G.xml` pada APK rilis
menunjukkan hanya `base-config` dengan `cleartextTrafficPermitted=false`.

`PinnedTls` membangun `SecurityContext(withTrustedRoots: false)`, memasang CA yang
diberikan, dan menolak semua sertifikat lain:

```dart
HttpClient createHttpClient() {
  final client = HttpClient(context: _context);
  client.badCertificateCallback = (_, _, _) => false;
  return client;
}
```

Uji negatifnya memakai server TLS sungguhan di loopback dengan dua CA berbeda:

| Skenario | Hasil |
| --- | --- |
| Sertifikat dari CA yang dipin | Terhubung, respons `ok` |
| Sertifikat dari CA lain yang juga sah | `HandshakeException`, koneksi ditolak |
| Berkas CA berisi teks biasa | `TlsException` saat start, tidak jatuh ke CA sistem |
| Sidik jari SHA-256 | 64 heksadesimal, berbeda antar CA |

![Uji negatif pinning](screenshots/04_uji_negatif_pinning.png)

**Keputusan yang disengaja.** Pinning tidak diaktifkan untuk `api.inferhub.dev` dan
Firebase. Keduanya domain pihak ketiga; memin CA mereka membuat aplikasi mati saat
mereka merotasi sertifikat, dan pin cadangan tidak bisa disiapkan. Jalur aktivasi
sudah ada (`PINNED_CA_ASSET`) dan dicatat sebagai R1.

---

## 8. Hardening build rilis

| Perubahan | Berkas | Bukti |
| --- | --- | --- |
| `allowBackup=false`, `fullBackupContent=false` | `AndroidManifest.xml` | `aapt2` APK rilis |
| `usesCleartextTraffic=false` | `AndroidManifest.xml` | `aapt2` APK rilis |
| Pengecualian cleartext hanya di debug | `src/debug/res/xml/` | `aapt2` pada dua varian |
| R8 minify + shrink | `android/app/build.gradle.kts` | APK turun dari 54.959.294 ke 52.047.506 byte |
| Aturan R8 untuk Flutter, Firebase, secure storage | `android/app/proguard-rules.pro` | build rilis berhasil |
| Obfuscation Dart + simbol terpisah | perintah build | `build/symbols/*.symbols` |
| Izin Advertising ID dibuang | `AndroidManifest.xml` (`tools:node="remove"`) | `aapt2 dump permissions` |

Perintah build yang dipakai:

```bash
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

Izin pada APK rilis setelah hardening:

| Izin | Asal | Alasan dipertahankan |
| --- | --- | --- |
| `INTERNET` | manifest aplikasi | Memanggil layanan AI dan posts |
| `ACCESS_NETWORK_STATE` | Firebase | Menentukan konektivitas untuk pengiriman telemetry |
| `WAKE_LOCK` | Firebase | Menyelesaikan pengiriman data saat perangkat tidur |
| `BIND_GET_INSTALL_REFERRER_SERVICE` | Play Install Referrer | Bawaan dependensi Firebase, tidak dipakai aktif |
| `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | AndroidX | Internal, tidak dapat dipakai aplikasi lain |
| `AD_ID`, `ACCESS_ADSERVICES_*` | Firebase Analytics | **Dibuang** karena aplikasi tidak beriklan |

Android juga menyusutkan nama berkas resource pada APK rilis (mis.
`res/xml/network_security_config.xml` menjadi `res/8G.xml`), sehingga struktur
internal tidak lagi terbaca dari daftar isi APK.

---

## 9. Privasi dan redaksi log

`AppLogger` hanya menulis saat `kDebugMode`, dan setiap baris melewati
`LogRedactor` sebelum sampai ke sink. Pola yang disamarkan: header
`Authorization: Bearer`, pasangan `api_key=`, `token=`, `password=`, `secret=`,
`sig=`, alamat email, dan string acak 32 karakter ke atas. Keluaran dibatasi 200
karakter supaya payload utuh tidak ikut tercatat.

| Uji | Harapan | Hasil |
| --- | --- | --- |
| Header Authorization | `Bearer <redacted>` | Lulus |
| Query `api_key=rahasia123` | `<redacted>`, nama parameter tetap | Lulus |
| Email di pesan galat | `<email>` | Lulus |
| Token JWT panjang | `<redacted>` | Lulus |
| Pesan biasa | Tidak berubah | Lulus |
| Logger dalam mode rilis | Tidak menulis apa pun | Lulus |
| Pesan galat `DioException` | Disamarkan sebelum ke sink | Lulus |

Prinsip data minimization juga diterapkan pada telemetry: `allowedTelemetryParams`
membatasi parameter ke `route`, `result`, `length_bucket`, `count`, `source`, dan
`scrubTelemetryMessage` membuang email serta token sebelum dikirim ke Crashlytics.
Isi catatan tidak pernah masuk parameter mana pun.

---

## 10. Pengujian dan verifikasi

| Pemeriksaan | Hasil |
| --- | --- |
| `flutter analyze` | `No issues found! (ran in 8.4s)` |
| `dart format --output=none --set-exit-if-changed .` | `Formatted 74 files (0 changed)` |
| `flutter test` | `All tests passed!` 95 test |
| Test baru minggu ini | 20 test di 5 berkas |
| `flutter pub outdated` | 25 paket terkunci versi lama, 28 punya versi baru yang tidak kompatibel |

| Berkas test baru | Jumlah test | Yang dijaga |
| --- | --- | --- |
| `test/log_redactor_test.dart` | 6 | Penyamaran kredensial dan batas panjang |
| `test/app_logger_test.dart` | 3 | Logger mati tidak menulis, baris disamarkan |
| `test/secure_token_store_test.dart` | 5 | Kedaluwarsa, logout, tanggal rusak |
| `test/secure_ai_config_store_test.dart` | 2 | API key masuk penyimpanan aman |
| `test/pinned_tls_test.dart` | 4 | Pinning menolak CA lain, gagal saat CA rusak |

![Hasil analisis](screenshots/05_hasil_analyze.png)
![Hasil test](screenshots/06_hasil_test.png)

---

## 11. Review dengan asisten AI

Catatan lengkap ada di [`docs/ai-review.md`](docs/ai-review.md). Enam usulan
diterima setelah diverifikasi, enam ditolak dengan alasan teknis. Yang paling
penting:

| Usulan AI | Keputusan | Alasan |
| --- | --- | --- |
| `badCertificateCallback` selalu `true` agar server uji bisa diakses | Ditolak | Membatalkan seluruh manfaat TLS |
| Pin CA `api.inferhub.dev` dan `jsonplaceholder.typicode.com` | Ditolak | Domain pihak ketiga, rapuh saat rotasi |
| Simpan API key di SharedPreferences dengan kunci di kode | Ditolak | Kunci di binary sama dengan tidak mengenkripsi |
| Root detection sebagai kontrol utama | Ditolak | Mudah dilewati, menambah jalur gagal |
| SQLCipher untuk seluruh basis data | Ditunda | Dependensi native dan tidak melindungi perangkat root; dicatat R3 |

Satu klaim AI juga terbukti keliru: "cleartext sudah ditolak karena manifest tidak
memuat `usesCleartextTraffic`". Nilai bawaan memang `false`, tetapi pengecualian
`domain-config` di berkas konfigurasi jaringan tetap membuka dua host. Klaim itu
hanya bisa dipatahkan dengan membaca berkasnya, dan itulah yang dikerjakan.

---

## 12. Risiko sisa

Ringkasan dari [`docs/risk-register.md`](docs/risk-register.md):

| ID | Risiko | Skor | Keputusan |
| --- | --- | --- | --- |
| R1 | MITM dengan sertifikat dari CA yang tidak dipin | 3 | Diterima; pinning siap diaktifkan bila server sendiri ada |
| R2 | Base URL pengguna tidak divalidasi skema | 4 | Diterima sementara; cleartext tetap ditolak konfigurasi jaringan |
| R3 | Catatan tersimpan teks biasa di SQLite | 4 | Diterima; di luar cakupan tugas, dicatat sebagai pekerjaan lanjutan |
| R4 | Dependensi terkunci versi lama | 4 | Diterima dengan pemantauan |
| R6 | Keystore rilis tanpa cadangan | 6 | Diterima dengan catatan; cadangan dibuat sebelum rilis Play Console |
| R8 | API key dicuri dan dipakai pihak lain | 3 | Diterima; pencabutan dilakukan di dashboard provider |

Risiko yang sudah ditutup: backup sandbox (L1), cleartext di rilis (L2), log berisi
token (L3), binary tanpa proteksi (L4), API key berpindah ke preferensi biasa (L5),
izin Advertising ID (L6).

---

## 13. Refleksi

Pekerjaan minggu ini menunjukkan bahwa sebagian besar masalah keamanan di aplikasi
ini bukan soal algoritma kriptografi, melainkan soal nilai bawaan dan jalur yang
tidak sengaja terbuka. `allowBackup` aktif secara bawaan, `usesCleartextTraffic`
terlihat aman di manifest padahal pengecualian ada di berkas lain, dan Firebase
membawa izin iklan tanpa diminta. Ketiganya ditemukan dengan membaca berkas, bukan
dengan menambah fitur.

Hal yang paling mengubah cara kerja: menulis uji negatif lebih dulu untuk setiap
perbaikan. Uji pinning memaksa saya membangun server TLS sungguhan di loopback,
dan dari situ terlihat bahwa `badCertificateCallback` saja tidak cukup untuk
memaksa pinning kalau CA sistem masih dipercaya. Tanpa uji itu, kode pinning bisa
terlihat benar padahal longgar.

Yang belum tuntas dan sebaiknya dikerjakan lebih dulu pada tugas berikutnya:
validasi skema base URL di UI (R2) dan cadangan keystore (R6). Keduanya murah,
tetapi berdampak besar bila terlewat.

---

## 14. Referensi

- OWASP Mobile Top 10 2024: <https://owasp.org/www-project-mobile-top-10/>
- OWASP MASVS: <https://mas.owasp.org/MASVS/>
- Flutter Security: <https://docs.flutter.dev/security>
- Android Network Security Configuration: <https://developer.android.com/privacy-and-security/security-config>
- `flutter_secure_storage`: <https://pub.dev/packages/flutter_secure_storage>
- UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi: <https://peraturan.bpk.go.id/Details/229798/uu-no-27-tahun-2022>

---

## 15. Kesimpulan

Sebelas temuan tercatat, delapan diperbaiki dengan bukti yang bisa diperiksa ulang,
satu disiapkan tanpa diaktifkan karena alasan teknis, dan dua diterima dengan
catatan risiko. Gerbang mesin bersih: analisis tanpa isu, format tanpa perubahan,
95 test lulus. APK rilis terobfuskasi, bertanda tangan upload key, tidak membuka
backup, tidak menerima cleartext, dan hanya meminta izin yang dipakai. Risiko sisa
yang paling relevan sudah ditulis beserta alasan keputusannya, bukan disembunyikan.
