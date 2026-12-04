# Catatan Review dengan Asisten AI

## 1. Prompt yang dipakai

> Tinjau aplikasi Flutter `week5_offline_notes` (catatan SQLite, fitur asisten AI
> dengan API key pengguna, telemetry Firebase, target Android) terhadap OWASP Mobile
> Top 10 2024. Untuk setiap risiko beri kontrol yang bisa diterapkan tanpa menambah
> layanan baru, sebutkan bukti yang bisa dikumpulkan di mesin lokal, dan tandai mana
> yang tidak layak untuk skala tugas kuliah.

Alat: asisten AI di terminal (Hermes), 5 Desember 2026. Keluaran awal dipakai sebagai
daftar kandidat, bukan sebagai keputusan.

## 2. Usulan yang diterima setelah diverifikasi

| Usulan | Verifikasi | Keputusan |
| --- | --- | --- |
| Matikan `allowBackup` dan `fullBackupContent` | Atribut terbaca di manifest APK rilis (`aapt2 dump xmltree`) | Diterima |
| Pindahkan pengecualian cleartext ke varian debug | APK rilis tidak lagi memuat `domain-config` | Diterima |
| Abstraksi `SecureKeyValueStore` agar API key tidak bisa pindah ke SharedPreferences | Test `secure_ai_config_store_test.dart` lulus tanpa perangkat | Diterima |
| Redaksi log terpusat dan hanya aktif saat debug | Test `log_redactor_test.dart` dan `app_logger_test.dart` | Diterima |
| R8 + `--obfuscate` + `split-debug-info` | Build rilis berhasil, berkas `*.symbols` terbentuk | Diterima |
| Konfigurasi endpoint lewat `--dart-define` | Hanya satu `defaultValue` di `app_config.dart` | Diterima |

## 3. Usulan yang ditolak

| Usulan AI | Alasan penolakan |
| --- | --- |
| `badCertificateCallback = (_, __, ___) => true` agar server uji bisa diakses | Membatalkan manfaat TLS sepenuhnya; sertifikat palsu apa pun diterima. Dipakai pendekatan CA terpin dengan `withTrustedRoots: false` |
| Pin sertifikat `api.inferhub.dev` dan `jsonplaceholder.typicode.com` | Keduanya domain pihak ketiga; rotasi sertifikat mereka akan mematikan aplikasi, dan kita tidak bisa menyiapkan pin cadangan |
| Simpan API key di `SharedPreferences` terenkripsi manual dengan kunci tetap di kode | Kunci yang ditanam di binary sama saja dengan tidak mengenkripsi; Keystore sudah menyediakan kunci yang tidak bisa diekstrak |
| Tambahkan root detection sebagai kontrol utama | Mudah dilewati, menambah jalur gagal untuk pengguna sah, dan codelab menempatkannya sebagai kontrol tambahan |
| Enkripsi seluruh basis data dengan SQLCipher sekarang | Menambah dependensi native, memperlambat query, dan tidak melindungi perangkat yang sudah di-root dengan akses memori. Dicatat sebagai R3, bukan dikerjakan |
| Sembunyikan API key dengan obfuscation saja | Obfuscation bukan enkripsi; string tetap bisa diekstrak. Key tetap harus di secure storage |

## 4. Klaim AI yang tidak terbukti

Asisten menyebut "cleartext sudah ditolak karena tidak ada `usesCleartextTraffic` di
manifest". Itu keliru: nilai bawaan `usesCleartextTraffic` pada targetSdk modern
memang `false`, tetapi pengecualian `domain-config` di `network_security_config.xml`
tetap membuka dua host. Klaim itu hanya bisa dipatahkan dengan membaca berkas
konfigurasi, bukan dari manifest. Setelah diperiksa, F2 tetap valid dan diperbaiki
dengan memisahkan konfigurasi per varian build.

## 5. Batas peran AI

Seluruh keputusan akhir, angka test, dan isi dokumen diperiksa terhadap kode dan
keluaran perintah di mesin ini. Tidak ada temuan yang dimasukkan hanya karena
disarankan asisten.
