# Laporan Tugas Minggu 14 | Deployment dan Monitoring

- **Nama Mahasiswa**: Sultan Nashira Ariva
- **NIM**: 244107020187
- **Tautan Repositori**: [244107020187-mobile-course](https://github.com/sultanariva/244107020187-mobile-course)
- **Status**: ✅

---

## 1. Tujuan

Menyiapkan kandidat rilis yang dapat ditelusuri dari commit sampai artefak,
mendistribusikannya ke perangkat uji, lalu memasang jalur telemetry untuk memantau
kesalahan dan penggunaan fitur setelah rilis. Fokus penilaian minggu ini bukan pada
"build hijau", melainkan pada bukti bahwa kandidat itu benar-benar bisa dipasang,
diamati, dan diputuskan lanjut atau ditahan berdasarkan data.

---

## 2. Ringkasan hasil

| Butir | Nilai |
| --- | --- |
| Versi aplikasi | `1.3.0` (build number `4`) |
| Application ID | `com.example.week5_offline_notes` |
| minSdk / targetSdk / compileSdk | 24 / 36 / 36 |
| Kandidat rilis (commit) | `95d7728` |
| APK release | 52,4 MB, SHA-256 `cb28e5a134cacaa6172680cf00c41406870a8400c8cfca2d4b02d8f2040b1827` |
| AAB release | 52,1 MB, SHA-256 `db1cd8183f5891ba3256fa70442e3b548e7e530f8aa5a6ca09f5f6dc5546ab59` |
| Tanda tangan | keystore upload lokal, `CN=Toyami Nekochi, OU=Mobile Course, O=Polinema, L=Malang, ST=Jawa Timur, C=ID` |
| SHA-256 sertifikat | `29:DD:89:1A:2C:C9:27:E6:20:67:62:D4:0E:3B:5C:18:ED:50:4B:D6:A6:F3:B5:58:CE:B3:59:A3:1E:4C:56:73` |
| Perangkat uji | emulator `Toyami_Phone`, Android 17 (API 37), `sdk_gphone16k_x86_64` |
| Analisis statis | `No issues found!` |
| Test | 75 test lulus |
| Distribusi | AAB diubah menjadi APK universal dengan `bundletool`, dipasang ke perangkat uji |

---

## 3. Dari CI ke rilis beta

Pipeline minggu 13 hanya membangun folder `13-week-13-ci-cd-automation`. Mulai
minggu ini workflow diubah menjadi **matrix** dua folder, sehingga kandidat rilis
minggu 14 ikut diperiksa dengan aturan yang sama:

```yaml
    strategy:
      fail-fast: false
      matrix:
        project:
          - 13-week-13-ci-cd-automation
          - 14-week-14-deployment-monitoring
```

Perubahan ini sekaligus menutup sebagian risiko R3 minggu 13 (folder minggu lain
tidak pernah dianalisis). Nama artefak kini memakai akhiran folder
(`android-builds-<folder>`) supaya dua matriks tidak saling menimpa.

Hasil pipeline pada commit `587a3c9`
([run 47308166713](https://github.com/sultanariva/244107020187-mobile-course/actions/runs/47308166713)):

| Job | Kesimpulan | Angka |
| --- | --- | --- |
| `... (14-week-14-deployment-monitoring)` | `success` | `No issues found! (ran in 13.6s)`, `75 tests passed`, APK 54,2 MB + AAB 52,9 MB |
| `... (13-week-13-ci-cd-automation)` | `success` | `68 tests passed`, APK + AAB |

| Artefak | Ukuran |
| --- | --- |
| `android-builds-14-week-14-deployment-monitoring` | 77.130.692 byte |
| `android-builds-13-week-13-ci-cd-automation` | 77.632.419 byte |

Ukuran artefak CI berbeda dari build lokal (54,2 MB vs 52,4 MB) karena CI tidak
punya `key.properties` dan membangun dengan debug key plus konfigurasi default. Ini
disengaja: material signing tidak boleh berada di runner. Artefak yang dilaporkan
sebagai kandidat rilis adalah hasil build lokal bertanda tangan upload key.

Alur kandidat rilis yang dijalankan:

1. kode minggu 14 disalin dari project nyata `week5_offline_notes` ke folder minggu;
2. versi dinaikkan, pemeriksaan dijalankan lokal, lalu build APK dan AAB;
3. artefak diverifikasi tanda tangan dan isinya, bukan hanya keberadaannya;
4. AAB diubah menjadi APK universal dan dipasang ke perangkat uji;
5. telemetry diuji di perangkat, hasilnya dipakai untuk keputusan rilis.

---

## 4. Menyiapkan kandidat rilis

### 4.1. Versi dan build number

| Butir | Sebelum | Sesudah |
| --- | --- | --- |
| `pubspec.yaml` | `1.0.0+1` | `1.3.0+4` |

Naik ke `1.3.0` karena minggu ini menambah kemampuan baru yang terlihat pengguna
(instrumen telemetry dan ringkasannya di halaman Pengaturan), dan itu perubahan
kompatibel. Build number naik ke `3` karena artefak baru diunggah. Build number
minggu 13 (`+2`) tidak dipakai ulang: setiap unggahan wajib punya nomor baru.

### 4.2. Signing rilis tanpa membocorkan kunci

Keystore dibuat lokal di `C:/Users/AXIOO/keystores/week14_upload.jks` dan tidak
pernah masuk repositori. `android/app/build.gradle.kts` membaca
`android/key.properties` bila ada, dan jatuh ke debug key bila tidak ada:

```kotlin
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
...
signingConfig = if (hasReleaseKeystore) {
    signingConfigs.getByName("release")
} else {
    signingConfigs.getByName("debug")
}
```

Pola ini penting untuk CI: runner tidak punya keystore, jadi build di CI tetap
berjalan (dengan debug key) tanpa pernah menyentuh material rahasia. `.gitignore`
root ditambah penjaga:

```text
**/android/key.properties
**/*.jks
**/*.keystore
```

Bukti tidak ada rahasia yang bocor: `grep -rn "gugImBxo" 14-week-14-deployment-monitoring`
menghasilkan 0 baris, dan `find . -name "key.properties" -o -name "*.jks"` di folder
minggu juga 0 hasil.

### 4.3. Pemeriksaan dan build

```text
$ flutter analyze --fatal-infos
Analyzing week5_offline_notes...
No issues found! (ran in 79.0s)

$ flutter test
00:21 +75: All tests passed!

$ dart format --output=none --set-exit-if-changed .
Formatted 52 files (0 changed) in 0.40 seconds.
```

Perintah build yang dipakai sama dengan codelab:

```text
flutter build appbundle --release   -> build/app/outputs/bundle/release/app-release.aab (52,1 MB)
flutter build apk --release         -> build/app/outputs/flutter-apk/app-release.apk (52,4 MB)
```

### 4.4. Artefak diverifikasi, bukan diasumsikan

| Pemeriksaan | Perintah | Hasil |
| --- | --- | --- |
| Metadata APK | `aapt dump badging` | `package: com.example.week5_offline_notes versionCode='4' versionName='1.3.0' compileSdkVersion='36'` |
| Tanda tangan APK | `apksigner verify --print-certs` | `CN=Toyami Nekochi, ...`, bukan `CN=Android Debug` |
| Tanda tangan AAB | `keytool -printcert -jarfile` | DN sama, SHA-256 `29:DD:89:...:56:73` |
| Isi AAB | `unzip -l` | 389 entri, termasuk `BundleConfig.pb`, `base/manifest/AndroidManifest.xml`, `base/dex/classes.dex` |
| Checksum | `sha256sum` | lihat tabel ringkasan |

Artefak dibangun dari working tree yang isinya sama dengan commit `95d7728`, lalu
build diulang dari tree yang sudah di-commit dan menghasilkan checksum identik:
`db1cd818…` untuk AAB dan `cb28e5a1…` untuk APK. Karena hasilnya sama, artefak yang
dilaporkan dapat dilacak ke satu commit, bukan ke keadaan working tree yang berubah-ubah.

Perbedaan penting dibanding minggu 13: artefak minggu 13 ditandatangani debug key
(`CN=Android Debug`), sehingga tidak layak didistribusikan. Artefak minggu 14 sudah
memakai kunci upload.

---

## 5. Distribusi ke penguji

### 5.1. Jalur yang tersedia dan yang tidak

Codelab menawarkan dua jalur: Google Play internal testing, atau Firebase App
Distribution bila akun Play Console tidak tersedia. **Keduanya tidak bisa dipakai**
di sini: tidak ada akun Play Console dan tidak ada akses project Firebase untuk
paket `com.example.week5_offline_notes`. Yang tersedia hanya project Firebase lama
`campus-notify-7769d` dengan paket `com.example.campus_notify`, yang tidak bisa
dipakai ulang untuk aplikasi ini.

Codelab secara eksplisit mengizinkan jalur alternatif selama keterbatasannya
didokumentasikan. Yang dipakai: **AAB diubah menjadi APK universal dengan
`bundletool`, lalu dipasang ke perangkat uji**. Ini bukan pengganti penuh distribusi
Play, tetapi membuktikan hal yang paling penting: artefak rilis yang dihasilkan
benar-benar dapat dipasang dan berjalan.

### 5.2. Bukti pemasangan dari AAB

```text
$ java -jar bundletool.jar build-apks --bundle=app-release.aab \
    --output=release.apks --mode=universal \
    --ks=week14_upload.jks --ks-key-alias=upload ...
$ unzip release.apks
  universal.apk  52,4 MB
$ adb install universal.apk
Performing Streamed Install
Success
```

| Pemeriksaan | Hasil |
| --- | --- |
| Pemasangan `universal.apk` | `Success` |
| `versionName` terpasang | `1.3.0` |
| Aktivitas terdepan | `com.example.week5_offline_notes/.MainActivity` |
| Tanda tangan `universal.apk` | SHA-256 `29dd891a...4c5673`, sama dengan keystore upload |
| Telemetry berjalan di build ini | `Peristiwa tercatat: 2` (`screen_view notes`, `screen_view settings`) |

![Aplikasi hasil AAB berjalan di perangkat uji](screenshots/01_aab_terpasang.png)

APK release yang dibangun langsung juga diuji dengan cara sama: dipasang dengan
`adb install -r`, diluncurkan, dan dipakai membuat catatan baru
(`screenshots/02_rilis_berjalan.png`).

---

## 6. Mengumpulkan crash dan event Analytics

### 6.1. Konfigurasi Firebase

Project Firebase `week5-offline-notes-4982a` didaftarkan khusus untuk paket
`com.example.week5_offline_notes`. Berkas `android/app/google-services.json`
(generated Firebase, bukan rahasia) dibaca plugin Gradle.

| Butir | Nilai |
| --- | --- |
| Project ID | `week5-offline-notes-4982a` |
| mobilesdk app id | `1:30198387082:android:01b556fcd78e564c747873` |
| Plugin Gradle | `com.google.gms.google-services` 4.4.4 |
| Dependensi | `firebase_core` ^5.2.0, `firebase_analytics` ^13.1.0, `firebase_crashlytics` ^6.1.0 |

Koleksi dinyalakan eksplisit di `main.dart` supaya build debug pun ikut mengirim:

```dart
await Firebase.initializeApp();
await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
```

### 6.2. Arsitektur telemetry

Kontrak `Telemetry` tetap dipertahankan, jadi penggantian implementasi tidak
menyentuh satu pun pemanggil.

| Berkas | Isi |
| --- | --- |
| `lib/core/telemetry/telemetry.dart` | antarmuka `Telemetry`: `logEvent`, `recordError`, riwayat, `Listenable` |
| `lib/core/telemetry/firebase_telemetry.dart` | implementasi rilis: kirim ke Analytics + Crashlytics, simpan salinan lokal |
| `lib/core/telemetry/telemetry_sanitizer.dart` | daftar putih parameter dan penyensoran pesan, dipakai kedua implementasi |
| `lib/core/telemetry/local_telemetry.dart` | implementasi tanpa jaringan, dipakai unit test |
| `lib/core/telemetry/telemetry_providers.dart` | memilih implementasi sesuai `Firebase.apps.isEmpty` |

Titik pemasangan instrumen:

| Berkas | Peristiwa |
| --- | --- |
| `main.dart` | `FlutterError.onError` dan `PlatformDispatcher.onError` meneruskan kesalahan ke `recordError(fatal: true)` |
| `routes.dart` | `screen_view` saat tab dibuka atau berpindah |
| `notes_page.dart` | `note_created` dengan `result` dan `length_bucket` |
| `note_detail_page.dart` | `screen_view` rute `note_detail` |
| `settings_page.dart` | ringkasan telemetry, tombol "Kosongkan" dan "Uji crash" |

Rancangan lengkap, termasuk daftar data yang sengaja tidak dikirim, ada di
[docs/telemetry-design.md](docs/telemetry-design.md).

### 6.3. Bukti crash terkirim ke Crashlytics

Tombol "Uji crash" melempar `StateError` sungguhan, sehingga jalur
`FlutterError.onError` -> `recordError(fatal: true)` -> Crashlytics yang teruji,
bukan pemanggilan manual. Log perangkat dengan `log.tag.FirebaseCrashlytics DEBUG`:

```text
D FirebaseCrashlytics: Crashlytics automatic data collection ENABLED by API.
D FirebaseCrashlytics: Logging app exception event to Firebase Analytics
D FirebaseCrashlytics: Crashlytics report successfully enqueued to DataTransport: 6B12A7A9029B00013152E6F686B1BE79
D FirebaseCrashlytics: Sending report through Google DataTransport: 6B12A7A9029B00013152E6F686B1BE79
I TRuntime.CctTransportBackend: Making request to: https://crashlyticsreports-pa.googleapis.com/v1/firelog/legacy/batchlog
I TRuntime.CctTransportBackend: Status Code: 200
I TRuntime.CctTransportBackend: Making request to: https://firebaselogging-pa.googleapis.com/v1/firelog/legacy/batchlog
I TRuntime.CctTransportBackend: Status Code: 200
```

`Status Code: 200` dari kedua endpoint adalah bukti server menerima laporan.
Bukan klaim dashboard, karena angka di dashboard diperiksa terpisah (bagian 6.4).

### 6.4. Verifikasi di dashboard Crashlytics

Laporan yang dikirim dari perangkat sudah terlihat di Firebase Console, bukan hanya
di log perangkat. Pemeriksaan dilakukan oleh pemilik akun pada 4 Desember 2026:

| Yang diperiksa | Hasil |
| --- | --- |
| Crash muncul di dashboard | ya |
| Versi | `1.3.0` |
| Pesan | `Uji crash minggu 14 dari halaman Pengaturan` |

![Dashboard Crashlytics](screenshots/06_crashlytics_dashboard.png)

Tangkapan layar diambil oleh pemilik akun Firebase, karena dashboard hanya bisa
dibuka dengan kredensial Google pemilik project.

Ini yang membedakan "sudah terkirim" dari "sudah diterima dan diproses": log
perangkat membuktikan pengiriman (HTTP 200), dashboard membuktikan data benar-benar
masuk ke sistem Crashlytics.

### 6.5. Bukti peristiwa dan kesalahan tercatat

![Peristiwa telemetry tercatat](screenshots/03_telemetry_peristiwa.png)

```text
Telemetry rilis
Peristiwa tercatat: 2
Laporan kesalahan: 0
• screen_view {route: settings}
• screen_view {route: notes}
```

Setelah tombol "Uji crash" ditekan, angka kesalahan naik seketika:

![Laporan kesalahan tercatat](screenshots/04_telemetry_kesalahan.png)

```text
Peristiwa tercatat: 2
Laporan kesalahan: 1
```

Saat pengujian ini ditemukan satu bug nyata: kartu ringkasan tidak ikut berubah
setelah `recordError`, karena tidak ada yang memicu rebuild. Perbaikannya adalah
membuat `Telemetry` turunan `Listenable` dan membungkus kartu dengan
`ListenableBuilder`. Tanpa perbaikan itu, angka di layar tetap 0 padahal laporan
sudah terkirim, dan itu bisa menyesatkan saat memutuskan rilis.

Perhatikan juga isi parameter `note_created`: hanya `result` dan `length_bucket`.
Judul catatan uji berisi "Catatan rilis minggu 14" dan teks itu tidak pernah muncul
di telemetry, baik di layar maupun di payload yang dikirim.

### 6.6. Uji unit untuk jalur telemetry

Tujuh test di `test/local_telemetry_test.dart`:

| Test | Yang dibuktikan |
| --- | --- |
| mencatat peristiwa beserta waktu dan parameter yang diizinkan | peristiwa tersimpan utuh |
| membuang parameter di luar daftar putih | `title`, `body`, `apiKey`, `email` dibuang |
| memotong nilai teks panjang menjadi 32 karakter | tidak ada nilai bebas panjang |
| menyensor email dan token pada laporan kesalahan | `<email>` dan `<redacted>` muncul, nilai asli hilang |
| membatasi riwayat pada `maxEvents` | yang terlama dibuang |
| `clear` mengosongkan peristiwa dan kesalahan | tombol Kosongkan bekerja |
| peristiwa tanpa parameter tetap tercatat | `app_open` tidak gagal |

---

## 7. Menguji telemetry dan mengambil keputusan rilis

| Yang diamati | Hasil | Tafsiran |
| --- | --- | --- |
| Laporan crash uji terkirim | `Status Code: 200` dari `crashlyticsreports-pa.googleapis.com` | server Crashlytics menerima laporan |
| Event Analytics terkirim | `Status Code: 200` dari `firebaselogging-pa.googleapis.com` | server Analytics menerima event |
| Aplikasi mati saat crash uji | `grep -ci "FATAL EXCEPTION"` = **0** | aplikasi tetap hidup karena kesalahan ditangkap handler |
| Peristiwa produk | 2 peristiwa pada sesi uji (`screen_view` settings, notes) | jalur instrumen aktif di build rilis |
| Data sensitif di telemetry | tidak ada judul, isi, email, atau token | daftar putih dan penyensoran berjalan |
| Ukuran artefak | APK 52,4 MB, AAB 52,1 MB | naik dari 51,5/50,1 MB karena SDK Firebase ikut dibundel |

**Keputusan: lanjutkan ke pengujian beta terbatas, belum ke produksi.** Alasannya:

- artefak bertanda tangan kunci upload, bukan debug key, sehingga bisa diunggah;
- pemasangan dari AAB berhasil dan aplikasi berjalan di perangkat uji;
- Crashlytics dan Analytics terbukti menerima data (HTTP 200), jadi masalah di
  perangkat penguji akan terkirim otomatis, bukan hanya lewat laporan manual;
- telemetry hanya mengirim parameter yang lolos daftar putih.

Yang **menahan** kenaikan ke produksi:

- belum ada pengujian di perangkat fisik, hanya emulator Android 17;
- belum ada data crash-free users dan retensi yang cukup untuk menilai stabilitas
  lintas perangkat; angka baru akan terkumpul setelah tester menjalankan build;
- distribusi belum lewat Play Console atau Firebase App Distribution, masih
  pemasangan langsung APK universal.

---

## 8. Tugas

| Butir tugas | Status | Bukti |
| --- | --- | --- |
| Kandidat beta dengan versi, build number, commit, AAB, hasil pemeriksaan | ✅ | bagian 4, tabel ringkasan |
| Distribusi ke Internal testing atau Firebase App Distribution | ⚠️ | tidak tersedia akunnya; jalur alternatif `bundletool` + `adb install` terdokumentasi di bagian 5 |
| Crashlytics + satu event Analytics, verifikasi di dashboard | ✅ | project `week5-offline-notes-4982a`, laporan terkirim HTTP 200 (bagian 6.3), angka di dashboard diperiksa pemilik akun (bagian 6.4) |
| `docs/release-report.md` berisi bukti, temuan, dampak, keputusan | ✅ | [docs/release-report.md](docs/release-report.md) |
| Catatan penggunaan AI, konteks log yang disamarkan, cara verifikasi | ✅ | bagian 7 `docs/release-report.md` |

Satu butir masih ⚠️: distribusi resmi lewat Play Console atau Firebase App
Distribution. Codelab menyediakan jalur alternatif bila akun Play Console tidak
tersedia, dan yang dipakai di sini adalah jalur alternatif itu. Bukan kelalaian,
tetapi memang belum ada akun developer yang bisa dipakai.

---

## 9. Refleksi

**Bukti apa yang diperlukan sebelum memperluas distribusi beta?**
Empat hal: artefak yang bisa dilacak ke satu commit, tanda tangan yang benar (bukan
debug key), hasil pemasangan nyata di perangkat, dan jalur telemetry yang terbukti
mengirim peristiwa. Tanpa yang terakhir, memperluas penguji hanya menambah orang
yang terkena masalah tanpa cara mengetahuinya.

**Bagaimana memutuskan menahan atau melanjutkan rilis?**
Dengan memisahkan sinyal dari bukti. Jumlah peristiwa dan hitungan kesalahan adalah
sinyal; keputusan diambil setelah memeriksa log perangkat dan memastikan tidak ada
`Unhandled Exception`. Kalau ada crash di alur utama, distribusi ditahan dan versi
perbaikan dibuat dengan build number baru.

**Data apa yang tidak perlu dikirim ke layanan monitoring?**
Isi dan judul catatan, kata kunci pencarian, API key, email, dan token. Semuanya
sudah dibuang sebelum data keluar dari aplikasi, bukan disaring di server. Prinsipnya:
kalau sebuah data tidak dipakai untuk memutuskan rilis, jangan dikumpulkan.

---

## 10. Referensi

- [Codelab Minggu 14: Deployment dan Monitoring](https://jti-polinema.github.io/flutter-codelab/14-minggu-14-deployment-monitoring/index.html)
- [Build and release an Android app](https://docs.flutter.dev/deployment/android)
- [Google Play: Internal testing](https://support.google.com/googleplay/android-developer/answer/9845334)
- [Firebase Crashlytics for Flutter](https://firebase.google.com/docs/crashlytics/flutter/get-started)
- [bundletool](https://github.com/google/bundletool)
- [Semantic Versioning](https://semver.org/)

---

## 11. Kesimpulan

Kandidat rilis `1.3.0+4` dibangun dari project nyata, ditandatangani dengan keystore
upload lokal yang tidak pernah masuk repositori, lalu diverifikasi tanda tangan dan
isinya. Crashlytics dan Analytics aktif lewat project Firebase
`week5-offline-notes-4982a`: satu crash uji dan satu event Analytics terkirim dengan
`Status Code: 200` dari server Google, dan aplikasi tidak mati karena kesalahan
ditangkap handler.

Distribusi belum lewat Play Console atau Firebase App Distribution karena akunnya
tidak tersedia. Jalur alternatif yang dipakai adalah mengubah AAB menjadi APK
universal dengan `bundletool` lalu memasangnya di perangkat uji: pemasangan
berhasil, aplikasi berjalan, dan telemetry bekerja di build hasil AAB.

Satu bug ditemukan saat pengujian minggu ini dan diperbaiki: kartu ringkasan
telemetry menampilkan angka basi karena tidak ada pemicu rebuild. Perbaikannya
adalah membuat `Telemetry` turunan `Listenable` dan membungkus kartu dengan
`ListenableBuilder`. Keputusan rilis: lanjut ke beta terbatas, tahan kenaikan ke
produksi sampai ada uji perangkat fisik dan data stabilitas dari penguji.
