# Threat Model | Aplikasi Catatan Offline (week5_offline_notes)

Dokumen ini menghubungkan aset yang dilindungi, ancaman yang relevan, dan kontrol
yang benar-benar ada di kode. Disusun dengan empat pertanyaan: apa yang dilindungi,
siapa yang berpotensi menyalahgunakan, bagaimana jalur serangannya, kontrol apa yang
tersedia.

## 1. Ruang lingkup

Aplikasi Flutter `com.example.week5_offline_notes` versi `1.4.0+5`. Fitur yang
berjalan: catatan lokal (SQLite), daftar posts dari REST API, asisten AI
(endpoint kompatibel OpenAI dengan API key milik pengguna), pengaturan mode gelap,
dan telemetry Crashlytics/Analytics. Tidak ada akun pengguna dan tidak ada server
milik sendiri; satu-satunya layanan pihak ketiga adalah provider AI dan Firebase.

## 2. Aset

| Aset | Lokasi | Tingkat | Alasan |
| --- | --- | --- | --- |
| API key provider AI | `flutter_secure_storage` (Keystore) | Terbatas | Kunci berbayar; bocor berarti pemakaian atas biaya pemilik |
| Isi catatan pengguna | SQLite `notes.db` di penyimpanan aplikasi | Konfidensial | Bisa memuat data pribadi, jadwal, atau informasi kampus |
| Riwayat percakapan asisten | memori proses | Konfidensial | Pertanyaan pengguna bisa memuat data pribadi |
| Data telemetry | Firebase Crashlytics/Analytics | Internal | Tidak boleh memuat judul catatan, email, atau token |
| Binary aplikasi | APK/AAB rilis | Internal | Membuka logika dan label internal memudahkan penyusunan serangan |
| Kredensial signing | `android/key.properties` di mesin pengembang | Terbatas | Bocor berarti penyerang bisa merilis pembaruan palsu |

## 3. Aktor dan kemampuan

| Aktor | Kemampuan | Contoh tindakan |
| --- | --- | --- |
| Pengguna jahat di perangkat yang sama | Menjalankan aplikasi, mengisi input | Menyisipkan prompt, memasukkan API key orang lain |
| Penyerang dengan akses fisik | Root/jailbreak, ADB backup, membuka direktori data | Membaca SQLite dan preferensi, menyalin token |
| Penyerang jaringan | Menguasai Wi-Fi publik, DNS, atau proxy | MITM dengan sertifikat palsu untuk mencuri API key |
| Pihak ketiga rantai pasok | Paket pub.dev dan SDK | Dependensi usang atau tidak terpelihara |
| Peneliti/pembalik binary | Membongkar APK | Mencari endpoint, kunci, atau logika tersembunyi |

## 4. Permukaan serangan

1. **Penyimpanan lokal**: `notes.db`, SharedPreferences (hanya preferensi tema),
   secure storage (API key).
2. **Jaringan**: `POST {baseUrl}/chat/completions`, `GET posts` dari
   `jsonplaceholder.typicode.com`, dan pengiriman telemetry ke Firebase.
3. **Log dan pesan galat**: `DioException` memuat URL, status, dan potongan respons.
4. **Build dan distribusi**: manifest, konfigurasi jaringan, signing, obfuscation.
5. **Input pengguna**: teks catatan, pertanyaan asisten, API key, base URL.

## 5. Ancaman per kategori OWASP Mobile Top 10 (2024)

| Kode | Ancaman konkret pada aplikasi ini | Kontrol saat ini | Status |
| --- | --- | --- | --- |
| M1 Improper Credential Usage | API key AI ditulis ke preferensi biasa atau log | Secure storage lewat `SecureKeyValueStore`; log disamarkan `LogRedactor` | Tertangani |
| M2 Inadequate Supply Chain | Dependensi usang membawa kerentanan | `pubspec.lock` dikunci, `flutter pub outdated` diperiksa tiap minggu | Sebagian, lihat R4 |
| M3 Insecure Auth/Authorization | Tidak ada autentikasi; otorisasi sepenuhnya di provider AI | Tidak ada sesi lokal; endpoint AI memakai key milik pengguna | Diterima, tanpa akun |
| M4 Insufficient Input Validation | Base URL diisi pengguna dan dipakai langsung | Skema URL tidak divalidasi; HTTPS dipaksa konfigurasi jaringan | Terbuka, lihat R2 |
| M5 Insecure Communication | Cleartext atau sertifikat palsu | Cleartext ditolak global; pinning tersedia dan teruji tetapi tidak aktif | Sebagian, lihat R1 |
| M6 Inadequate Privacy Controls | Judul catatan atau email ikut telemetry | Daftar putih parameter telemetry; pesan disensor sebelum dikirim | Tertangani |
| M7 Insufficient Binary Protections | APK rilis mudah dibongkar | R8 minify + shrink, obfuscation Dart, `split-debug-info` | Tertangani |
| M8 Security Misconfiguration | Backup terbuka, debug aktif, cleartext di rilis | `allowBackup=false`, `usesCleartextTraffic=false`, debug flag bawaan Gradle | Tertangani |
| M9 Insecure Data Storage | API key di SharedPreferences | API key di secure storage; catatan di SQLite sandbox aplikasi | Sebagian, lihat R3 |
| M10 Insufficient Cryptography | Kriptografi buatan sendiri | Tidak ada kriptografi kustom; hanya primitif platform | Tertangani |

## 6. Jalur serangan yang dinilai paling relevan

**Jalur A, pencurian API key lewat perangkat root.** Penyerang memasang aplikasi,
memasukkan key, lalu membaca `/data/data/com.example.week5_offline_notes/`. Sebelum
hardening, key masih aman (secure storage) tetapi data lain terbuka dan backup ADB
bisa menyalin seluruh sandbox. Setelah hardening, backup dinonaktifkan dan key tetap
berada di Keystore.

**Jalur B, MITM di jaringan publik.** Penyerang menyadap permintaan ke provider AI.
Kontrol: TLS wajib, cleartext ditolak, pinning siap diaktifkan bila server berada di
bawah kendali sendiri. Tanpa pinning, sertifikat palsu hanya bisa lolos bila
penyerang berhasil memasang CA di perangkat.

**Jalur C, kebocoran lewat log dan telemetry.** Kesalahan jaringan dicatat lengkap
termasuk URL, lalu terkirim ke Crashlytics. Kontrol: `AppLogger` hanya aktif di debug
dan setiap baris melewati redaksi; parameter telemetry dibatasi daftar putih.

## 7. Kontrol yang menjadi prioritas

| Prioritas | Kontrol | Alasan |
| --- | --- | --- |
| 1 | Secure storage untuk API key dan token (M1, M9) | Kredensial bernilai uang; murah diterapkan |
| 2 | Manifest dan konfigurasi jaringan (M8, M5) | Satu baris konfigurasi, dampak besar |
| 3 | Redaksi log (M6) | Mencegah kebocoran tidak sengaja ke layanan pihak ketiga |
| 4 | Build terobfuskasi (M7) | Menaikkan biaya analisis binary |
| 5 | Pinning (M5) | Efektif hanya untuk server sendiri; disiapkan, belum diaktifkan |

## 8. Yang sengaja tidak dikerjakan

- **Enkripsi basis data catatan (SQLCipher).** Menambah dependensi native baru,
  memperlambat query, dan tidak melindungi dari perangkat yang sudah di-root dengan
  akses memory. Dicatat sebagai R3.
- **Pinning domain pihak ketiga.** Provider AI dan Firebase tidak berada di bawah
  kendali pemilik aplikasi; memin CA mereka membuat aplikasi mati saat mereka
  merotasi sertifikat. Dicatat sebagai R1.
- **Root detection.** Codelab menyebutnya sebagai kontrol tambahan, bukan pengganti.
  Deteksi di klien mudah dilewati dan menambah jalur gagal untuk pengguna sah.
