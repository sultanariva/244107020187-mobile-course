# Risk Register | Aplikasi Catatan Offline

Skala: kemungkinan (1 jarang, 2 mungkin, 3 sering) dan dampak (1 rendah, 2 sedang,
3 tinggi). Skor = kemungkinan x dampak. Risiko dengan skor 6 ke atas wajib punya
keputusan tertulis, bukan hanya catatan.

| ID | Risiko | Aset | Kemungkinan | Dampak | Skor | Kontrol yang ada | Keputusan |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R1 | MITM dengan sertifikat palsu dari CA yang tidak dipin | API key, isi percakapan | 1 | 3 | 3 | TLS wajib, cleartext ditolak, pinning tersedia tetapi tidak aktif | **Diterima.** Endpoint milik pihak ketiga; pinning CA mereka rapuh saat rotasi. Diaktifkan lewat `--dart-define=PINNED_CA_ASSET` bila server sendiri sudah ada |
| R2 | Base URL diisi pengguna tanpa validasi skema, sehingga `http://` atau host asing dipakai | API key | 2 | 2 | 4 | Konfigurasi jaringan menolak cleartext, jadi `http://` gagal saat runtime | **Diterima sementara.** Validasi `https://` di UI dicatat sebagai pekerjaan lanjutan |
| R3 | Catatan pengguna tersimpan sebagai teks di SQLite sandbox, terbaca pada perangkat root | Isi catatan | 2 | 2 | 4 | Backup dimatikan, data di sandbox aplikasi, tidak ada sinkronisasi | **Diterima.** Enkripsi basis data (SQLCipher) menambah dependensi native dan tidak melindungi perangkat yang sudah di-root |
| R4 | Dependensi terkunci pada versi lebih lama (25 paket) | Seluruh aplikasi | 2 | 2 | 4 | `pubspec.lock` dikunci, `flutter pub outdated` diperiksa, `crypto` dipromosikan jadi dependensi langsung | **Diterima dengan pemantauan.** Pembaruan besar dilakukan setelah semester, bukan di tengah tugas |
| R5 | APK debug membuka cleartext ke `10.0.2.2` dan `127.0.0.1` | Data uji | 1 | 1 | 1 | Berkas konfigurasi terpisah di `src/debug`, tidak ikut build rilis | **Diterima.** Hanya untuk menguji server lokal di emulator |
| R6 | Keystore rilis hanya ada di satu mesin, tanpa cadangan | Kredensial signing | 2 | 3 | 6 | `key.properties` di luar repo, `.gitignore` menutup `*.jks` | **Diterima dengan catatan.** Cadangan terenkripsi di luar mesin belum dibuat; disebut sebagai keterbatasan |
| R7 | Penyerang dengan akses fisik dapat menyalin APK dan membaca string internal | Binary | 3 | 1 | 3 | Obfuscation Dart, R8 minify/shrink, simbol dipisah dari APK | **Diterima.** Obfuscation menaikkan biaya analisis, bukan mencegahnya |
| R8 | API key dicuri dari klien lalu dipakai pihak lain; tidak ada pencabutan dari aplikasi | Kuota/biaya provider | 1 | 3 | 3 | Key disimpan terenkripsi, tidak pernah dikirim ke layanan selain provider, tidak dicatat di log | **Diterima.** Pencabutan dilakukan di dashboard provider, di luar kendali aplikasi |
| R9 | Riwayat percakapan hanya di memori; bila proses mati, tidak ada data tertinggal | Isi percakapan | 1 | 1 | 1 | Tidak ada persistensi riwayat | **Diterima**, dan justru mengurangi paparan |
| R10 | Parameter telemetry baru ikut terkirim tanpa disaring | Data pribadi | 1 | 2 | 2 | Daftar putih `allowedTelemetryParams`, sensor pesan sebelum kirim | **Termitigasi** oleh test `local_telemetry_test` |

## Risiko yang tidak lagi berlaku

| ID | Risiko lama | Ditutup oleh |
| --- | --- | --- |
| L1 | Backup Android menyalin seluruh sandbox termasuk basis data catatan | `android:allowBackup="false"` dan `fullBackupContent="false"` |
| L2 | Pengecualian cleartext ikut ke APK rilis | Konfigurasi jaringan dipisah ke `src/debug` |
| L3 | Token dan URL bertanda tangan tercetak di log | `AppLogger` (hanya debug) + `LogRedactor` |
| L4 | Nama kelas dan string internal terbaca dari APK rilis | R8 + `--obfuscate` + `split-debug-info` |
| L5 | API key berpotensi pindah ke SharedPreferences saat refactor | Satu pintu `SecureKeyValueStore` dengan test |
| L6 | Izin Advertising ID terbaca walau aplikasi tidak beriklan | `tools:node="remove"` pada tiga izin itu |

## Keputusan yang perlu ditinjau ulang

1. R1 bila aplikasi kelak memakai backend sendiri: aktifkan pinning, simpan CA di
   `assets/certs/`, dan siapkan pin cadangan sebelum rotasi.
2. R3 bila catatan mulai memuat data akademik resmi: enkripsi basis data menjadi
   wajib, bukan opsional.
3. R6 sebelum rilis ke Play Console: buat cadangan keystore terenkripsi dan simpan
   di dua lokasi.
