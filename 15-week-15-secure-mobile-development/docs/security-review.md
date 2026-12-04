# Security Review | Aplikasi Catatan Offline

Review dilakukan pada `C:\Users\AXIOO\week5_offline_notes` (kode sumber yang
menghasilkan folder minggu ini), versi `1.4.0+5`, commit kandidat dicatat pada
`README.md`. Setiap temuan punya bukti yang bisa diperiksa ulang dan satu nama test
yang menjaganya.

## 1. Metode

1. Membaca manifest, konfigurasi jaringan, dan skrip build Android.
2. Menyisir kode dengan pencarian teks: `print(`, `debugPrint`, `SharedPreferences`,
   `http://`, `apiKey`, `Bearer`, `badCertificateCallback`.
3. Menjalankan gerbang mesin: `flutter analyze`, `dart format --set-exit-if-changed`,
   `flutter test`.
4. Memeriksa APK rilis hasil build: manifest dengan `aapt2`, isi berkas, dan
   keberadaan simbol terpisah.
5. Uji negatif dijalankan untuk setiap perbaikan berprioritas tinggi, bukan hanya
   jalur sukses.

## 2. Ringkasan temuan

| ID | Temuan | Kategori OWASP | Tingkat | Status |
| --- | --- | --- | --- | --- |
| F1 | Backup Android aktif; sandbox termasuk `notes.db` bisa disalin lewat ADB backup | M8, M9 | Tinggi | Diperbaiki |
| F2 | Pengecualian cleartext `10.0.2.2` dan `127.0.0.1` berada di konfigurasi `main`, ikut ke APK rilis | M5 | Tinggi | Diperbaiki |
| F3 | Release build tanpa minify, shrink, dan obfuscation Dart | M7 | Sedang | Diperbaiki |
| F4 | Tidak ada abstraksi penyimpanan aman; API key hanya terlindungi selama tidak ada refactor | M1 | Sedang | Diperbaiki |
| F5 | Tidak ada siklus hidup token: token kedaluwarsa tidak punya jalur hapus otomatis | M1 | Sedang | Diperbaiki (infrastruktur) |
| F6 | Tidak ada logger terpusat; pesan `DioException` memuat URL dan potongan respons | M6 | Sedang | Diperbaiki |
| F7 | Base URL endpoint tertanam di kode, tidak bisa diganti per environment | M8 | Rendah | Diperbaiki |
| F8 | Tidak ada certificate pinning | M5 | Sedang | Siap, tidak diaktifkan (R1) |
| F9 | Dependensi terkunci pada versi lama | M2 | Rendah | Diterima (R4) |
| F10 | Komponen `exported` dan permission | M8 | Info | Tidak ada temuan pada komponen |
| F11 | Izin Advertising ID (`AD_ID`, `ACCESS_ADSERVICES_*`) ikut masuk lewat Firebase Analytics padahal aplikasi tidak menayangkan iklan | M6 | Sedang | Diperbaiki |

## 3. Temuan dan bukti

### F1 Backup Android aktif

**Bukti sebelum perbaikan.** `android/app/src/main/AndroidManifest.xml` tidak memuat
atribut `allowBackup`, sehingga nilai bawaan Android (`true`) berlaku. Siapa pun yang
menjalankan `adb backup` pada build debug dapat menyalin `notes.db` dan isi
SharedPreferences tanpa perlu root.

**Dampak.** Isi catatan pribadi dan preferensi keluar dari perangkat lewat kabel USB.

**Mitigasi.** `android:allowBackup="false"` dan `android:fullBackupContent="false"`.
**Verifikasi.** Atribut terbaca pada manifest APK rilis hasil `aapt2 dump xmltree`
(lampiran `03_manifest_rilis.png` di folder screenshots).

### F2 Pengecualian cleartext ikut ke rilis

**Bukti sebelum perbaikan.** `res/xml/network_security_config.xml` (satu berkas di
`main`) membuka `cleartextTrafficPermitted="true"` untuk `10.0.2.2` dan `127.0.0.1`.
Berkas di `main` dipakai semua varian build, jadi APK rilis menerima HTTP polos ke
dua host itu.

**Dampak.** Permintaan berisi API key bisa dikirim tanpa TLS bila base URL diarahkan
ke salah satu host tersebut.

**Mitigasi.** Konfigurasi `main` hanya memuat `base-config cleartextTrafficPermitted="false"`.
Pengecualian dipindah ke `android/app/src/debug/res/xml/network_security_config.xml`
sehingga hanya ada di build debug.

**Verifikasi.** `aapt2 dump xmltree` pada APK rilis menunjukkan konfigurasi tanpa
`domain-config`; berkas debug masih memuat dua domain.

### F3 Release build tanpa proteksi binary

**Bukti sebelum perbaikan.** `android/app/build.gradle.kts` hanya mengatur
`signingConfig`. Tidak ada `isMinifyEnabled`, tidak ada `shrinkResources`, dan build
dijalankan tanpa `--obfuscate`, sehingga nama kelas dan string Dart tetap terbaca
dari APK.

**Mitigasi.** `isMinifyEnabled = true`, `isShrinkResources = true`, berkas
`android/app/proguard-rules.pro`, dan build dengan
`flutter build apk --release --obfuscate --split-debug-info=build/symbols`.

**Verifikasi.** Berkas simbol terpisah terbentuk (`build/symbols/*.symbols`), ukuran
APK turun dibanding build minggu 14 (52,4 MB), dan `flutter symbolize` berhasil
membaca kembali stack trace dari simbol itu.

### F4 Tidak ada abstraksi penyimpanan aman

**Bukti sebelum perbaikan.** `SecureAiConfigStore` menerima `FlutterSecureStorage`
langsung, sehingga perilakunya tidak bisa diuji tanpa perangkat dan setiap pemakaian
baru berpotensi memilih SharedPreferences.

**Mitigasi.** Antarmuka `SecureKeyValueStore` (`lib/core/security/secure_key_value_store.dart`)
dengan implementasi `FlutterSecureKeyValueStore`; `SecureAiConfigStore` hanya
bergantung pada antarmuka itu.

**Verifikasi.** `test/secure_ai_config_store_test.dart` membuktikan nilai masuk ke
penyimpanan aman dan dipangkas spasinya, tanpa perangkat.

### F5 Tidak ada siklus hidup token

**Bukti sebelum perbaikan.** Tidak ada kelas yang menyimpan access/refresh token.
Aplikasi belum punya autentikasi, tetapi FCM dan fitur lanjutan akan membutuhkannya,
dan menambahkannya tanpa aturan kedaluwarsa mudah berakhir dengan token basi yang
tetap dipakai.

**Mitigasi.** `SecureTokenStore` dengan tiga slot terpisah, penghapusan otomatis saat
token kedaluwarsa atau tanggalnya tidak terbaca, dan `clear()` untuk logout.

**Verifikasi.** `test/secure_token_store_test.dart` lima skenario: token berlaku,
token kedaluwarsa dihapus, logout membersihkan semua slot, refresh token hilang, dan
tanggal rusak diperlakukan sebagai kedaluwarsa.

### F6 Tidak ada logger terpusat dan redaksi

**Bukti sebelum perbaikan.** Pencarian `print(` dan `debugPrint` di `lib/` tidak
menemukan apa pun, tetapi `AssistantRepositoryImpl` menangkap `DioException` lalu
menyusun pesan dari `e.message` dan `e.error`; isi itu bisa memuat URL dan potongan
respons. Tidak ada tempat tunggal yang menjamin penyamaran.

**Mitigasi.** `AppLogger` (hanya menulis saat `kDebugMode`) dan `LogRedactor`
(Authorization, pasangan kunci=nilai, email, token panjang, batas 200 karakter).
Pemanggilan pertama dipasang di `AssistantRepositoryImpl`.

**Verifikasi.** `test/log_redactor_test.dart` enam kasus, termasuk pesan biasa yang
harus tetap utuh; `test/app_logger_test.dart` membuktikan logger mati tidak menulis
apa pun dan baris yang keluar sudah tersamarkan.

### F7 Base URL tertanam di kode

**Mitigasi.** `AppConfig.apiBaseUrl` dari `String.fromEnvironment('API_BASE_URL')`,
dipakai sebagai `defaultBaseUrl`. API key tidak ikut ke `--dart-define` karena
nilai itu ikut terkompilasi ke binary.

**Verifikasi.** `grep -rn "api.inferhub.dev" lib` menunjukkan hanya ada satu
`defaultValue` di `app_config.dart`, tidak ada alamat uji atau kunci di kode fitur.

### F8 Certificate pinning belum ada

**Mitigasi.** `PinnedTls` membangun `SecurityContext(withTrustedRoots: false)` dari CA
yang diberikan, `badCertificateCallback` selalu `false`, dan sidik jari SHA-256 bisa
dihitung dari berkas PEM.

**Verifikasi.** `test/pinned_tls_test.dart` menjalankan server TLS sungguhan di
loopback: CA yang dipin diterima, CA lain ditolak dengan `HandshakeException`, isi
berkas yang bukan sertifikat gagal saat start, dan sidik jari berbentuk 64 heksadesimal.

**Keputusan.** Tidak diaktifkan untuk endpoint pihak ketiga (R1). Jalur aktivasi:
`--dart-define=PINNED_CA_ASSET=assets/certs/api_ca.pem` setelah CA dimiliki sendiri.

### F9 Dependensi

`flutter pub outdated` mencatat 25 paket terkunci pada versi lebih lama dan 28 paket
punya versi baru yang tidak kompatibel dengan batasan saat ini. Tidak ada paket yang
berhenti dirawat pada jalur kritis. `crypto` dipromosikan dari dependensi transitif
menjadi langsung karena dipakai menghitung sidik jari sertifikat.

### F10 Komponen exported dan permission

`MainActivity` bersifat `exported="true"` karena merupakan launcher; tidak ada
komponen lain yang diekspor. Tidak ada temuan.

### F11 Izin Advertising ID dibawa dependensi

**Bukti sebelum perbaikan.** `aapt2 dump permissions` pada APK rilis menampilkan
`com.google.android.gms.permission.AD_ID`, `ACCESS_ADSERVICES_AD_ID`, dan
`ACCESS_ADSERVICES_ATTRIBUTION` yang masuk lewat manifest `firebase_analytics`.
Aplikasi tidak menayangkan iklan dan tidak memakai identitas iklan.

**Dampak.** Identifier iklan perangkat terbaca oleh dependensi yang tidak
membutuhkannya, bertentangan dengan prinsip minimisasi data.

**Mitigasi.** Ketiga izin dibuang di manifest aplikasi dengan `tools:node="remove"`.

**Verifikasi.** `aapt2 dump permissions` pada APK hasil build ulang hanya memuat
`INTERNET`, `ACCESS_NETWORK_STATE`, `WAKE_LOCK`,
`BIND_GET_INSTALL_REFERRER_SERVICE`, dan permission internal dynamic receiver
(lampiran `03_manifest_rilis.png` di folder screenshots).

## 4. Uji negatif yang dijalankan

| Skenario | Harapan | Bukti |
| --- | --- | --- |
| Sertifikat dari CA lain | Koneksi ditolak, bukan diterima dengan peringatan | `pinned_tls_test.dart`: `HandshakeException` |
| Berkas CA rusak | Gagal saat start, tidak jatuh ke CA sistem | `pinned_tls_test.dart`: `TlsException` |
| Token kedaluwarsa | Dihapus dan tidak dikembalikan | `secure_token_store_test.dart` |
| Tanggal kedaluwarsa rusak | Diperlakukan sebagai kedaluwarsa | `secure_token_store_test.dart` |
| Baris log memuat token | Tersamarkan sebelum sampai sink | `app_logger_test.dart` |
| Logger dalam mode rilis | Tidak menulis sama sekali | `app_logger_test.dart` (enabled: false) |
| Pesan biasa | Tidak ikut tersamarkan | `log_redactor_test.dart` |

## 5. Batasan review

- Uji pinning memakai CA uji buatan sendiri; tidak ada server produksi yang bisa
  diuji tanpa akun.
- Pembacaan sandbox aplikasi lewat `run-as` hanya berlaku untuk build debug.
- Enkripsi basis data catatan tidak diperiksa karena tidak diterapkan (R3).
- Analisis dinamis (Frida, MobSF) tidak dijalankan; review bersifat statis plus uji
  unit dan uji build.
