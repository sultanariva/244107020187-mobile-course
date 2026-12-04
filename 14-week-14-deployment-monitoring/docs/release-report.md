# Release Report Minggu 14

Dokumen ini adalah catatan rilis kandidat beta: apa yang dibangun, ke mana
didistribusikan, apa yang ditemukan saat diuji, dan keputusan yang diambil.

## 1. Identitas kandidat rilis

| Butir | Nilai |
| --- | --- |
| Versi / build number | `1.3.0` / `4` |
| Application ID | `com.example.week5_offline_notes` |
| Commit kandidat | `95d7728` |
| Tanggal build | 4 Desember 2026 |
| APK | `app-release.apk`, 52,4 MB, SHA-256 `cb28e5a134cacaa6172680cf00c41406870a8400c8cfca2d4b02d8f2040b1827` |
| AAB | `app-release.aab`, 52,1 MB, SHA-256 `db1cd8183f5891ba3256fa70442e3b548e7e530f8aa5a6ca09f5f6dc5546ab59` |
| Alias kunci | `upload` (`week14_upload.jks`, di luar repositori) |
| Sertifikat | `CN=Toyami Nekochi, OU=Mobile Course, O=Polinema, L=Malang, ST=Jawa Timur, C=ID` |
| SHA-256 sertifikat | `29:DD:89:1A:2C:C9:27:E6:20:67:62:D4:0E:3B:5C:18:ED:50:4B:D6:A6:F3:B5:58:CE:B3:59:A3:1E:4C:56:73` |
| Project Firebase | `week5-offline-notes-4982a` |

Pemeriksaan pada commit kandidat:

| Pemeriksaan | Hasil |
| --- | --- |
| `dart format --output=none --set-exit-if-changed .` | `59 files (0 changed)` |
| `flutter analyze --fatal-infos` | `No issues found! (ran in 39.7s)` |
| `flutter test` | `All tests passed!` (75 test) |
| `flutter build apk --release` | `app-release.apk (52.4MB)` |
| `flutter build appbundle --release` | `app-release.aab (52.1MB)` |

## 2. Bukti distribusi

### 2.1. Layanan distribusi yang tersedia

| Layanan | Status | Alasan |
| --- | --- | --- |
| Google Play Console (internal testing) | tidak tersedia | tidak ada akun developer Play untuk aplikasi ini |
| Firebase App Distribution | tidak tersedia | akun Firebase yang ada dipakai untuk Crashlytics/Analytics, tanpa akses App Distribution |

### 2.2. Jalur yang dipakai

AAB diubah menjadi APK universal memakai `bundletool` 1.18.1, lalu dipasang ke
perangkat uji dengan `adb`. Ini bukan pengganti distribusi Play, tetapi membuktikan
bahwa artefak rilis dapat dipasang dan berjalan.

```text
$ java -jar bundletool.jar build-apks --bundle=app-release.aab \
    --output=release.apks --mode=universal \
    --ks=week14_upload.jks --ks-key-alias=upload
$ unzip release.apks
  universal.apk
$ adb install universal.apk
Performing Streamed Install
Success
```

| Bukti | Hasil |
| --- | --- |
| Pemasangan | `Success` |
| `dumpsys package ... versionName` | `1.3.0` |
| Aktivitas terdepan setelah diluncurkan | `com.example.week5_offline_notes/.MainActivity` |
| Tanda tangan `universal.apk` | SHA-256 `29dd891a2cc927e6206762d40e3b5c18ed504bd6a6f3b558ceb359a31e4c5673` |
| Telemetry pada build hasil AAB | peristiwa `screen_view` tercatat |
| Perangkat | emulator `Toyami_Phone`, Android 17 (API 37), `sdk_gphone16k_x86_64` |

## 3. Hasil uji di perangkat

| Skenario | Langkah | Hasil |
| --- | --- | --- |
| Aplikasi terbuka dari build rilis | `adb shell am start` | `MainActivity` menjadi aktivitas terdepan |
| Membuat catatan baru | FAB, isi judul, tombol Simpan | catatan muncul di daftar dengan label `belum tersinkron` |
| Berpindah tab | tap tab Pengaturan | peristiwa `screen_view {route: settings}` tercatat |
| Ringkasan telemetry | buka kartu "Telemetry rilis" | 2 peristiwa, 0 kesalahan |
| Crash uji | tombol "Uji crash" melempar `StateError` | laporan kesalahan menjadi 1 seketika, Crashlytics menerima HTTP 200 |
| Verifikasi dashboard | Firebase Console dibuka pemilik akun | crash versi `1.3.0` tampil dengan pesan uji (screenshot `06_crashlytics_dashboard.png`) |
| Kesalahan fatal tak sengaja | `grep -ci "FATAL EXCEPTION"` | 0 |

## 4. Temuan

| # | Temuan | Dampak | Tindakan |
| --- | --- | --- | --- |
| T1 | AAB pertama dibangun sebelum kode final | Artefak tidak memuat fitur yang dilaporkan | Build ulang setelah kode final; checksum build ulang identik |
| T2 | Signing rilis sebelumnya masih debug key | Artefak tidak layak distribusi | Keystore upload dibuat, dipakai bila `key.properties` ada |
| T3 | CI hanya memeriksa satu folder minggu | Kode minggu 14 tidak pernah diperiksa pipeline | Workflow diubah menjadi matrix dua folder |
| T4 | Tanpa `key.properties` build rilis akan gagal bila signing wajib | CI tidak bisa membangun | Signing dibuat opsional dengan fallback debug key |
| T5 | Kartu telemetry menampilkan angka basi setelah `recordError` | Angka di layar 0 padahal laporan sudah terkirim; bisa menyesatkan keputusan rilis | `Telemetry` dibuat turunan `Listenable`, kartu dibungkus `ListenableBuilder`, diuji ulang di perangkat |
| T6 | Efek tombol uji crash tidak langsung terlihat di layar | Pengujian awal tampak "tidak bekerja" padahal laporan terkirim | Kegagalan kirim dan kegagalan render dipisahkan; verifikasi lewat log Crashlytics |

## 5. Keputusan rilis

**Lanjut ke beta terbatas, tahan kenaikan ke produksi.**

Alasan melanjutkan:

1. kandidat dapat dilacak ke satu commit dan artefaknya diverifikasi tanda tangan;
2. pemasangan nyata dari AAB berhasil dan aplikasi berjalan;
3. Crashlytics dan Analytics menerima data (`Status Code: 200` dari kedua endpoint),
   sehingga masalah di perangkat penguji akan terkirim otomatis;
4. tidak ada kesalahan fatal tak sengaja selama pengujian;
5. telemetry hanya mengirim parameter yang lolos daftar putih.

Alasan menahan ke produksi:

1. pengujian baru di emulator, belum di perangkat fisik;
2. belum ada data crash-free users dan retensi yang cukup untuk menilai stabilitas;
3. distribusi belum lewat Play Console atau Firebase App Distribution.

## 6. Langkah berikutnya

| # | Langkah | Prasyarat |
| --- | --- | --- |
| 1 | Menguji di minimal satu perangkat fisik | perangkat |
| 2 | Memantau crash-free users setelah tester menjalankan build | tester aktif |
| 3 | Menyimpan checksum artefak otomatis di ringkasan CI (risiko R2 minggu 13) | — |
| 4 | Mengunggah AAB ke internal testing Play Console | akun Play Console |

## 7. Penggunaan AI dan verifikasi

Alat yang dipakai: asisten kode berbasis LLM (Hermes Agent), dengan saya sebagai
pengambil keputusan akhir.

### 7.1. Konteks yang diberikan dan yang disamarkan

| Diberikan | Disamarkan atau tidak diberikan |
| --- | --- |
| Struktur folder `lib/`, nama kelas, potongan kode layar Pengaturan | isi catatan pengguna |
| Teks codelab minggu 14 | API key provider AI |
| Log build Gradle, log `flutter test`, log Crashlytics perangkat | password keystore dan isi `key.properties` |
| `google-services.json` (konfigurasi publik, bukan rahasia) | contoh email dan token pada uji penyensoran (fiktif) |

### 7.2. Usulan AI dan keputusan

| Usulan AI | Keputusan | Alasan |
| --- | --- | --- |
| Memasang `firebase_crashlytics` tanpa `google-services.json` | **Ditolak** | plugin Gradle gagal pada build; harus ada project Firebase lebih dulu |
| Menaruh path keystore dan password di `build.gradle.kts` | **Ditolak** | rahasia masuk repositori dan log Gradle |
| Signing kondisional dengan fallback debug key | **Diterima** | CI tetap bisa membangun tanpa material rahasia |
| Mencatat judul catatan pada `note_created` | **Ditolak** | data pribadi; diganti `length_bucket` |
| Daftar hitam parameter terlarang | **Ditolak** | parameter baru otomatis lolos; diganti daftar putih |
| Menyensor email dan token sebelum dikirim | **Diterima** | dibuktikan test penyensoran |
| Menyimpan telemetry di `SharedPreferences` | **Ditolak** | riwayat monitoring tidak perlu bertahan di perangkat |
| `ref.keepAlive()` pada provider telemetry | **Diterima** | tanpa itu provider di-dispose Riverpod 3 dan peristiwa hilang |
| Kartu telemetry memakai `setState` biasa | **Ditolak (bug nyata)** | `recordError` dipanggil dari handler global, bukan dari widget, sehingga tidak ada rebuild; diganti `ListenableBuilder` |
| `import` Kotlin setelah blok `plugins {}` | **Ditolak (galat nyata)** | Kotlin mewajibkan `import` di awal berkas |

### 7.3. Cara verifikasi

| Usulan | Verifikasi |
| --- | --- |
| Kontrak `Telemetry` dan kedua implementasi | `flutter analyze --fatal-infos` → `No issues found!` |
| Penyaringan dan penyensoran | 7 test `local_telemetry_test.dart` → `All tests passed!` (75 total) |
| Signing rilis | `apksigner verify --print-certs` → `CN=Toyami Nekochi` |
| Firebase terhubung | log `Crashlytics automatic data collection ENABLED by API` |
| Laporan sampai ke server | `Status Code: 200` dari `crashlyticsreports-pa.googleapis.com` dan `firebaselogging-pa.googleapis.com` |
| Angka di layar tidak basi | setelah tap "Uji crash", hitungan berubah 0 → 1 tanpa pindah tab |
| Tidak ada data sensitif terkirim | parameter `note_created` hanya `result` dan `length_bucket` |

## 8. Batas yang harus dinyatakan

1. Distribusi tidak melalui Play Console atau Firebase App Distribution, melainkan
   pemasangan langsung APK universal hasil konversi AAB.
2. Pengujian hanya pada emulator, bukan perangkat fisik.
3. Angka crash-free users, retensi, dan funnel belum bisa dilaporkan karena data
   baru terkumpul setelah tester menjalankan build. Yang dilaporkan di sini adalah
   bukti pengiriman, bukan analisis tren.
4. Riwayat telemetry di layar hanya salinan sesi di perangkat; sumber data lintas
   perangkat adalah dashboard Firebase.
