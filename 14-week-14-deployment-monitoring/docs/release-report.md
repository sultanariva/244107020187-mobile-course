# Release Report Minggu 14

Dokumen ini adalah catatan rilis kandidat beta: apa yang dibangun, ke mana
didistribusikan, apa yang ditemukan saat diuji, dan keputusan yang diambil.

## 1. Identitas kandidat rilis

| Butir | Nilai |
| --- | --- |
| Versi / build number | `1.2.0` / `3` |
| Application ID | `com.example.week5_offline_notes` |
| Commit kandidat | `f00bc5f` |
| Tanggal build | 4 Desember 2026 |
| APK | `app-release.apk`, 51,5 MB, SHA-256 `fd44e1aa1c9058ef7c75cc06ad3733cd78b36d897a9e55399b0c9ed22d603b83` |
| AAB | `app-release.aab`, 50,1 MB, SHA-256 `1805e686180e6ca1d03bf274addf6af39bb3358fda323806c3bf85eb765ee32f` |
| Alias kunci | `upload` (`week14_upload.jks`, di luar repositori) |
| Sertifikat | `CN=Toyami Nekochi, OU=Mobile Course, O=Polinema, L=Malang, ST=Jawa Timur, C=ID` |
| SHA-256 sertifikat | `29:DD:89:1A:2C:C9:27:E6:20:67:62:D4:0E:3B:5C:18:ED:50:4B:D6:A6:F3:B5:58:CE:B3:59:A3:1E:4C:56:73` |

Pemeriksaan pada commit kandidat:

| Pemeriksaan | Hasil |
| --- | --- |
| `dart format --output=none --set-exit-if-changed .` | `52 files (0 changed)` |
| `flutter analyze --fatal-infos` | `No issues found! (ran in 79.0s)` |
| `flutter test` | `All tests passed!` (75 test) |
| `flutter build apk --release` | `app-release.apk (51.5MB)` |
| `flutter build appbundle --release` | `app-release.aab (50.1MB)` |

## 2. Bukti distribusi

### 2.1. Layanan yang tidak tersedia

| Layanan | Status | Alasan |
| --- | --- | --- |
| Google Play Console (internal testing) | tidak tersedia | tidak ada akun Play Console untuk aplikasi ini |
| Firebase App Distribution | tidak tersedia | tidak ada project Firebase untuk paket `com.example.week5_offline_notes` |
| Firebase Crashlytics / Analytics | tidak tersedia | membutuhkan `google-services.json` dari project yang sama |

Project Firebase yang ada di mesin pengembang hanya `campus-notify-7769d` dengan
paket `com.example.campus_notify`. Project itu tidak bisa dipakai ulang: paket
aplikasi berbeda, dan menambahkan paket baru butuh akses ke console Firebase.

### 2.2. Jalur yang dipakai

AAB diubah menjadi APK universal memakai `bundletool` 1.18.1, lalu dipasang ke
perangkat uji dengan `adb`. Ini bukan pengganti distribusi Play, tetapi membuktikan
bahwa artefak rilis dapat dipasang dan berjalan.

```text
$ java -jar bundletool.jar build-apks --bundle=app-release.aab \
    --output=release.apks --mode=universal \
    --ks=week14_upload.jks --ks-key-alias=upload
$ unzip release.apks
  universal.apk  51,5 MB
$ adb install universal.apk
Performing Streamed Install
Success
```

| Bukti | Hasil |
| --- | --- |
| Pemasangan | `Success` |
| `dumpsys package ... versionName` | `1.2.0` |
| Aktivitas terdepan setelah diluncurkan | `com.example.week5_offline_notes/.MainActivity` |
| Tanda tangan `universal.apk` | SHA-256 `29dd891a2cc927e6206762d40e3b5c18ed504bd6a6f3b558ceb359a31e4c5673` |
| Telemetry pada build hasil AAB | `Peristiwa tercatat: 2` |
| Perangkat | emulator `Toyami_Phone`, Android 17 (API 37), `sdk_gphone16k_x86_64` |

APK release yang dibangun langsung juga diuji: dipasang dengan `adb install -r`,
diluncurkan, lalu dipakai membuat catatan baru untuk memicu peristiwa
`note_created`.

## 3. Hasil uji di perangkat

| Skenario | Langkah | Hasil |
| --- | --- | --- |
| Aplikasi terbuka dari build rilis | `adb shell am start` | `MainActivity` menjadi aktivitas terdepan |
| Membuat catatan baru | FAB, isi judul, tombol Simpan | catatan muncul di daftar dengan label `belum tersinkron` |
| Berpindah tab | tap tab Pengaturan | peristiwa `screen_view {route: settings}` tercatat |
| Ringkasan telemetry | buka kartu "Telemetry rilis" | 3 peristiwa, 0 kesalahan |
| Simulasi laporan kesalahan | tombol "Uji laporan crash" | laporan kesalahan menjadi 1, pesan tersensor |
| Kesalahan tak tertangani | `adb logcat -d \| grep -c "Unhandled Exception"` | 0 |
| Kesalahan fatal | `grep -ci "FATAL EXCEPTION"` | 0 |

## 4. Temuan

| # | Temuan | Dampak | Tindakan |
| --- | --- | --- | --- |
| T1 | AAB pertama (15.04) dibangun sebelum kode telemetry selesai (15.07) | Artefak tidak memuat fitur yang dilaporkan | AAB dibangun ulang setelah kode final; hanya artefak hasil build ulang yang dilaporkan |
| T2 | Signing rilis sebelumnya masih memakai debug key | Artefak tidak layak distribusi | Keystore upload dibuat, `signingConfig` memakai kunci itu bila `key.properties` ada |
| T3 | CI hanya memeriksa satu folder minggu | Kode minggu 14 tidak pernah diperiksa pipeline | Workflow diubah menjadi matrix dua folder |
| T4 | Tanpa `key.properties`, build rilis akan gagal bila konfigurasi signing wajib | CI tidak bisa membangun artefak | Konfigurasi dibuat opsional dengan fallback ke debug key, dan status debug di CI dicatat sebagai risiko |
| T5 | Telemetry lokal hanya di memori | Riwayat hilang saat aplikasi ditutup | Diterima untuk demonstrasi; dicatat sebagai batas, bukan cacat tersembunyi |
| T6 | Tidak ada data crash-free users | Keputusan rilis hanya berdasar uji manual | Kenaikan ke produksi ditahan sampai Crashlytics aktif |

## 5. Keputusan rilis

**Lanjut ke beta terbatas, tahan kenaikan ke produksi.**

Alasan melanjutkan:

1. kandidat dapat dilacak ke satu commit dan artefaknya diverifikasi tanda tangan;
2. pemasangan nyata dari AAB berhasil dan aplikasi berjalan;
3. tidak ada kesalahan tak tertangani atau crash selama pengujian;
4. telemetry aktif dan hanya mengirim parameter yang lolos daftar putih.

Alasan menahan ke produksi:

1. Crashlytics belum aktif, sehingga crash di perangkat penguji tidak terkirim
   otomatis;
2. pengujian baru di emulator, belum di perangkat fisik;
3. belum ada data retensi atau funnel untuk menilai dampak rilis.

## 6. Langkah berikutnya

| # | Langkah | Prasyarat |
| --- | --- | --- |
| 1 | Membuat project Firebase dan mendaftarkan paket `com.example.week5_offline_notes` | akses akun Google/Firebase |
| 2 | Menambahkan `firebase_core`, `firebase_analytics`, `firebase_crashlytics` | langkah 1 |
| 3 | Membuat `FirebaseTelemetry implements Telemetry` dan mengganti isi `telemetryProvider` | langkah 2 |
| 4 | Mengunggah AAB ke internal testing Play Console dan mengundang penguji | akun Play Console |
| 5 | Menguji di minimal satu perangkat fisik | perangkat |
| 6 | Menyimpan checksum artefak otomatis di ringkasan CI (risiko R2 minggu 13) | — |

## 7. Penggunaan AI dan verifikasi

Bagian ini mencatat apa yang dikerjakan dengan bantuan AI, konteks yang disamarkan,
dan cara setiap usulan diperiksa. Alat yang dipakai: asisten kode berbasis LLM
(Hermes Agent), dengan saya sebagai pengambil keputusan akhir.

### 7.1. Konteks yang diberikan dan yang disamarkan

| Diberikan | Disamarkan atau tidak diberikan |
| --- | --- |
| Struktur folder `lib/`, nama kelas, potongan kode layar Pengaturan | isi catatan pengguna |
| Teks codelab minggu 14 | API key provider AI (hanya disebut "disimpan di secure storage") |
| Log build Gradle dan log `flutter test` | password keystore dan isi `key.properties` |
| Contoh pesan kesalahan untuk menguji penyensoran | email dan token asli (contohnya fiktif) |

Log yang dikirim ke AI selalu berupa keluaran perintah build/test. Tidak ada log
perangkat berisi data pengguna yang dikirim, karena aplikasi belum menyimpan data
nyata di perangkat uji.

### 7.2. Usulan AI dan keputusan

| Usulan AI | Keputusan | Alasan |
| --- | --- | --- |
| Memasang `firebase_crashlytics` langsung sesuai codelab | **Ditolak** | tidak ada `google-services.json` untuk paket ini; memasang plugin tanpa berkas itu membuat build gagal dan tidak bisa diverifikasi |
| Menaruh path keystore dan password langsung di `build.gradle.kts` | **Ditolak** | rahasia akan masuk repositori dan terbaca di log Gradle |
| Membuat `key.properties` dibaca kondisional dengan fallback debug key | **Diterima** | CI tetap bisa membangun artefak tanpa material rahasia |
| Mencatat judul catatan pada peristiwa `note_created` agar mudah dianalisis | **Ditolak** | judul adalah data pribadi pengguna; diganti `length_bucket` |
| Daftar hitam parameter terlarang (`blacklist`) | **Ditolak** | parameter baru otomatis lolos; diganti daftar putih `allowedParams` |
| Menyensor email dan token dengan regex sebelum menyimpan pesan kesalahan | **Diterima** | dibuktikan test `menyensor email dan token pada laporan kesalahan` |
| Menyimpan telemetry di `SharedPreferences` agar bertahan setelah aplikasi ditutup | **Ditolak** | riwayat monitoring tidak perlu bertahan di perangkat; memori cukup dan tidak menambah data tersimpan |
| Menambahkan `ref.keepAlive()` pada provider telemetry | **Diterima** | tanpa itu provider di-dispose otomatis di Riverpod 3 dan semua peristiwa hilang |
| Menaruh blok `import` di bawah `plugins {}` pada `build.gradle.kts` | **Ditolak (galat nyata)** | Kotlin mewajibkan `import` di awal berkas; Gradle gagal dengan `Expecting an element` |

### 7.3. Cara verifikasi

Setiap usulan yang diterima diperiksa dengan alat, bukan dengan membaca ulang kode:

| Usulan | Verifikasi |
| --- | --- |
| Kontrak `Telemetry` dan implementasi lokal | `flutter analyze --fatal-infos` → `No issues found!` |
| Penyaringan dan penyensoran | 7 test di `test/local_telemetry_test.dart` → `All tests passed!` (75 total) |
| Signing rilis | `apksigner verify --print-certs` → `CN=Toyami Nekochi`, bukan `CN=Android Debug` |
| Artefak dapat dipasang | `bundletool` + `adb install` → `Success`, aplikasi berjalan |
| Telemetry aktif di build rilis | ringkasan di halaman Pengaturan menampilkan 3 peristiwa dan 1 kesalahan |
| Tidak ada data sensitif terkirim | parameter `note_created` hanya `result` dan `length_bucket`; judul catatan tidak muncul |

## 8. Batas yang harus dinyatakan

1. Tidak ada dashboard Crashlytics atau Analytics dalam laporan ini karena layanan
   itu belum aktif. Angka crash-free users, retensi, dan funnel tidak tersedia dan
   tidak dikarang.
2. Distribusi tidak melalui Play Console atau Firebase App Distribution, melainkan
   pemasangan langsung APK universal hasil konversi AAB.
3. Pengujian hanya pada emulator, bukan perangkat fisik.
4. Riwayat telemetry bersifat sementara (di memori) dan hilang saat aplikasi ditutup.
