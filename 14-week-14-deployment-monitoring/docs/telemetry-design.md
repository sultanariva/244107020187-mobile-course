# Desain Telemetry Minggu 14

Dokumen ini menjelaskan data apa yang dikumpulkan aplikasi setelah rilis, data apa
yang sengaja tidak dikumpulkan, dan mengapa.

## 1. Peristiwa yang dicatat

| Nama peristiwa | Kapan | Parameter | Nilai yang mungkin |
| --- | --- | --- | --- |
| `screen_view` | Halaman atau tab dibuka | `route` | `notes`, `posts`, `assistant`, `settings`, `note_detail` |
| `note_created` | Setelah pengguna menyimpan catatan baru | `result`, `length_bucket` | `ok`/`failure`; `empty`/`short`/`medium`/`long` |
| `app_error` | Kesalahan framework atau kesalahan yang dilaporkan manual | `source`, `result` | nama kelas exception; pesan yang sudah disensor |

Semua parameter melewati daftar putih `LocalTelemetry.allowedParams`
(`route`, `result`, `length_bucket`, `count`, `source`). Kunci di luar daftar itu
dibuang sebelum disimpan, sehingga penambahan parameter baru di kode tidak otomatis
mengirim data baru.

## 2. Data yang sengaja tidak dikumpulkan

| Data | Alasan |
| --- | --- |
| Judul dan isi catatan | Isi pribadi pengguna. Yang dikirim hanya kelas panjang judul (`length_bucket`) |
| Kata kunci pencarian | Bisa membocorkan kebiasaan dan minat pengguna |
| ID catatan | Bukan sinyal produk; cukup nama rute |
| API key provider AI | Rahasia. Disimpan hanya di `flutter_secure_storage` perangkat |
| Email dan token di pesan kesalahan | Disensor dengan pola `<email>` dan `<redacted>` sebelum disimpan |
| Lokasi, kontak, IMEI, advertising ID | Tidak dibutuhkan untuk keputusan rilis apa pun |

Penyensoran ada di `LocalTelemetry._scrub`: setiap alamat email diganti `<email>`,
setiap deretan karakter 20+ tanpa spasi diganti `<redacted>`, lalu pesan dipotong
120 karakter. Tujuannya agar stack trace tetap bisa dipakai untuk triase tanpa ikut
membawa rahasia.

## 3. Batas penyimpanan

- Maksimum 50 peristiwa dan 50 laporan kesalahan; yang terlama dibuang lebih dulu.
- Riwayat disimpan di memori proses. Aplikasi ditutup, riwayat hilang.
- Tombol "Kosongkan" di halaman Pengaturan menghapus seluruh riwayat.

Batas ini disengaja: tanpa backend, riwayat yang tumbuh terus hanya membebani memori
tanpa memberi nilai tambah.

## 4. Bentuk kontrak untuk penggantian ke Firebase

`lib/core/telemetry/telemetry.dart` mendefinisikan antarmuka `Telemetry` dengan dua
metode: `logEvent` dan `recordError`. `LocalTelemetry` adalah implementasi tanpa
jaringan. Untuk mengaktifkan Firebase, cukup:

1. tambahkan `firebase_core`, `firebase_analytics`, `firebase_crashlytics` dan
   `google-services.json` untuk paket `com.example.week5_offline_notes`;
2. buat kelas `FirebaseTelemetry implements Telemetry` yang memanggil
   `FirebaseAnalytics.logEvent` dan `FirebaseCrashlytics.recordError`;
3. ganti isi `telemetryProvider` di `lib/core/telemetry/telemetry_providers.dart`.

Pemanggil di `main.dart`, `routes.dart`, `notes_page.dart`,
`note_detail_page.dart`, dan `settings_page.dart` tidak perlu diubah.

## 5. Keterbatasan yang harus dinyatakan

Crashlytics dan Analytics **belum aktif** pada build ini karena akun Firebase untuk
paket aplikasi ini tidak tersedia. Yang terbukti berjalan adalah jalur instrumen:
peristiwa tercatat dengan parameter tersaring, kesalahan tercatat dengan pesan
tersensor, dan keduanya terlihat di halaman Pengaturan. Angka crash-free users,
retensi, dan dashboard tidak bisa dilaporkan dan tidak dikarang.
