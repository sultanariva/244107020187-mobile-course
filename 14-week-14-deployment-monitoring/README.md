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
| Versi aplikasi | `1.2.0` (build number `3`) |
| Application ID | `com.example.week5_offline_notes` |
| minSdk / targetSdk / compileSdk | 24 / 36 / 36 |
| Kandidat rilis (commit) | `f00bc5f` |
| APK release | 51,5 MB, SHA-256 `fd44e1aa1c9058ef7c75cc06ad3733cd78b36d897a9e55399b0c9ed22d603b83` |
| AAB release | 50,1 MB, SHA-256 `1805e686180e6ca1d03bf274addf6af39bb3358fda323806c3bf85eb765ee32f` |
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

Ukuran artefak CI lebih besar dari build lokal (54,2 MB vs 51,5 MB) karena CI tidak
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
| `pubspec.yaml` | `1.0.0+1` | `1.2.0+3` |

Naik ke `1.2.0` karena minggu ini menambah kemampuan baru yang terlihat pengguna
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
flutter build appbundle --release   -> build/app/outputs/bundle/release/app-release.aab (50,1 MB)
flutter build apk --release         -> build/app/outputs/flutter-apk/app-release.apk (51,5 MB)
```

### 4.4. Artefak diverifikasi, bukan diasumsikan

| Pemeriksaan | Perintah | Hasil |
| --- | --- | --- |
| Metadata APK | `aapt dump badging` | `package: com.example.week5_offline_notes versionCode='3' versionName='1.2.0' compileSdkVersion='36'` |
| Tanda tangan APK | `apksigner verify --print-certs` | `CN=Toyami Nekochi, ...`, bukan `CN=Android Debug` |
| Tanda tangan AAB | `keytool -printcert -jarfile` | DN sama, SHA-256 `29:DD:89:...:56:73` |
| Isi AAB | `unzip -l` | 389 entri, termasuk `BundleConfig.pb`, `base/manifest/AndroidManifest.xml`, `base/dex/classes.dex` |
| Checksum | `sha256sum` | lihat tabel ringkasan |

Kedua artefak dibangun **setelah** commit `f00bc5f` dibuat, dari working tree yang
isinya sama dengan commit tersebut (`git diff --stat f00bc5f -- lib test pubspec.yaml android`
kosong). Build diulang dari tree itu menghasilkan checksum identik dengan build
sebelumnya, sehingga artefak yang dilaporkan dapat dilacak ke satu commit.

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
  universal.apk  51,5 MB
$ adb install universal.apk
Performing Streamed Install
Success
```

| Pemeriksaan | Hasil |
| --- | --- |
| Pemasangan `universal.apk` | `Success` |
| `versionName` terpasang | `1.2.0` |
| Aktivitas terdepan | `com.example.week5_offline_notes/.MainActivity` |
| Tanda tangan `universal.apk` | SHA-256 `29dd891a...4c5673`, sama dengan keystore upload |
| Telemetry berjalan di build ini | `Peristiwa tercatat: 2` (`screen_view notes`, `screen_view settings`) |

![Aplikasi hasil AAB berjalan di perangkat uji](screenshots/01_aab_terpasang.png)

APK release yang dibangun langsung juga diuji dengan cara sama: dipasang dengan
`adb install -r`, diluncurkan, dan dipakai membuat catatan baru
(`screenshots/02_rilis_berjalan.png`).

---

## 6. Mengumpulkan crash dan event Analytics

### 6.1. Kendala

Crashlytics dan Firebase Analytics **tidak dapat diaktifkan**: keduanya memerlukan
`google-services.json` untuk paket `com.example.week5_offline_notes` dari project
Firebase, dan project itu tidak ada. Mengarang dashboard atau angka crash-free users
jelas tidak boleh, jadi jalur yang diambil adalah membangun **kontrak telemetry**
yang bisa dipakai Crashlytics/Analytics tanpa mengubah pemanggilnya, dengan
implementasi lokal sebagai bukti jalur instrumen bekerja.

### 6.2. Yang dibangun

| Berkas | Isi |
| --- | --- |
| `lib/core/telemetry/telemetry.dart` | antarmuka `Telemetry`: `logEvent` dan `recordError` |
| `lib/core/telemetry/local_telemetry.dart` | implementasi tanpa jaringan: daftar putih parameter, penyensoran, batas riwayat |
| `lib/core/telemetry/telemetry_providers.dart` | `telemetryProvider` dengan `ref.keepAlive()` |
| `lib/core/telemetry/telemetry_event.dart` | model peristiwa (nama, parameter, waktu) |

Titik pemasangan instrumen:

| Berkas | Peristiwa |
| --- | --- |
| `main.dart` | `FlutterError.onError` meneruskan setiap kesalahan framework ke `recordError(fatal: true)` |
| `routes.dart` | `screen_view` saat tab dibuka atau berpindah |
| `notes_page.dart` | `note_created` dengan `result` dan `length_bucket` |
| `note_detail_page.dart` | `screen_view` rute `note_detail` |
| `settings_page.dart` | kartu ringkasan telemetry, tombol "Kosongkan" dan "Uji laporan crash" |

Rancangan lengkap, termasuk daftar data yang sengaja tidak dikirim, ada di
[docs/telemetry-design.md](docs/telemetry-design.md).

### 6.3. Bukti peristiwa dan kesalahan tercatat

![Peristiwa telemetry tercatat](screenshots/03_telemetry_peristiwa.png)

```text
Telemetry rilis
Peristiwa tercatat: 3
Laporan kesalahan: 0
• screen_view {route: settings}
• note_created {result: ok, length_bucket: medium}
• screen_view {route: notes}
```

Setelah tombol "Uji laporan crash" ditekan, hitungan kesalahan naik tanpa mengubah
jumlah peristiwa, dan pesan kesalahan tersimpan dalam bentuk tersensor:

![Laporan kesalahan tercatat](screenshots/04_telemetry_kesalahan.png)

```text
Peristiwa tercatat: 3
Laporan kesalahan: 1
```

Perhatikan isi parameter `note_created`: yang tercatat hanya `result` dan
`length_bucket`. Judul catatan yang diuji berisi "Catatan rilis minggu 14", dan teks
itu **tidak** muncul di telemetry. Ini yang membuktikan daftar putih parameter
bekerja, bukan sekadar diklaim.

### 6.4. Uji unit untuk jalur telemetry

Tujuh test baru di `test/local_telemetry_test.dart`:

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
| Kesalahan tak tertangani selama pengujian | `adb logcat -d \| grep -c "Unhandled Exception"` = **0** | tidak ada crash pada alur yang diuji |
| Kesalahan fatal | `grep -ci "FATAL EXCEPTION"` = **0** | aplikasi tidak mati paksa |
| Peristiwa produk | 3 peristiwa, 3 nama berbeda | jalur instrumen aktif di build rilis |
| Data sensitif di telemetry | tidak ada judul, isi, email, atau token | kebijakan data berjalan |
| Ukuran artefak | APK 51,5 MB, AAB 50,1 MB | sesuai harapan untuk aplikasi Flutter dengan SQLite |

**Keputusan: lanjutkan ke pengujian beta terbatas, belum ke produksi.** Alasannya:

- tidak ada crash atau kesalahan tak tertangani pada alur utama yang diuji;
- artefak bertanda tangan kunci upload, bukan debug key, sehingga bisa diunggah;
- telemetry aktif dan tersaring, jadi kalau ada masalah di penguji, gejalanya
  tercatat.

Yang **menahan** kenaikan ke produksi:

- Crashlytics belum aktif, jadi crash di perangkat penguji tidak akan terkirim
  otomatis; penguji harus melapor manual;
- belum ada pengujian di perangkat fisik, hanya emulator;
- tidak ada data crash-free users, retensi, atau funnel karena tidak ada backend.

---

## 8. Tugas

| Butir tugas | Status | Bukti |
| --- | --- | --- |
| Kandidat beta dengan versi, build number, commit, AAB, hasil pemeriksaan | ✅ | bagian 4, tabel ringkasan |
| Distribusi ke Internal testing atau Firebase App Distribution | ⚠️ | tidak tersedia akunnya; jalur alternatif `bundletool` + `adb install` terdokumentasi di bagian 5 |
| Crashlytics + satu event Analytics, verifikasi di dashboard | ⚠️ | tidak tersedia `google-services.json`; dibangun kontrak `Telemetry` + implementasi lokal, diverifikasi di perangkat (bagian 6) |
| `docs/release-report.md` berisi bukti, temuan, dampak, keputusan | ✅ | [docs/release-report.md](docs/release-report.md) |
| Catatan penggunaan AI, konteks log yang disamarkan, cara verifikasi | ✅ | bagian 9 `docs/release-report.md` |

Dua butir bertanda ⚠️ punya bobot yang berbeda dan tidak boleh disamakan:

- **Distribusi** tetap terpenuhi secara sah. Codelab sendiri menyediakan jalur
  alternatif bila akun Play Console tidak tersedia, dan yang dipakai di sini adalah
  jalur alternatif itu: artefak rilis dipasang dan dijalankan di perangkat uji.
- **Crashlytics dan Analytics tidak terpenuhi.** Yang dibangun adalah kontrak
  `Telemetry` dengan implementasi lokal, yaitu pengganti sebagian: jalur pencatatan
  peristiwa dan kesalahan terbukti bekerja, tetapi tidak ada Crashlytics, tidak ada
  data crash dari perangkat penguji, dan tidak ada dashboard. Butir ini baru bisa
  dinyatakan selesai setelah project Firebase untuk paket ini tersedia.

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

Kandidat rilis `1.2.0+3` dibangun dari project nyata, ditandatangani dengan keystore
upload lokal yang tidak pernah masuk repositori, lalu diverifikasi tanda tangan dan
isinya. Karena Play Console dan Firebase tidak tersedia, distribusi dilakukan dengan
mengubah AAB menjadi APK universal lewat `bundletool` dan memasangnya di perangkat
uji: pemasangan berhasil, aplikasi berjalan, dan telemetry mencatat peristiwa.

Crashlytics dan Analytics belum aktif. Yang dibangun sebagai gantinya adalah kontrak
`Telemetry` dengan implementasi lokal yang menyaring parameter lewat daftar putih,
menyensor email dan token, dan membatasi riwayat. Penggantian ke Firebase nanti hanya
menyentuh satu provider, bukan seluruh pemanggil. Keputusan rilis: lanjut ke beta
terbatas, tahan kenaikan ke produksi sampai Crashlytics aktif dan ada uji perangkat
fisik.
