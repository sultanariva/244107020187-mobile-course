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

## 4. Dua implementasi, satu kontrak

`lib/core/telemetry/telemetry.dart` mendefinisikan antarmuka `Telemetry`. Ada dua
implementasi:

| Implementasi | Dipakai saat | Perilaku |
| --- | --- | --- |
| `FirebaseTelemetry` | `Firebase.apps` tidak kosong (aplikasi berjalan normal) | kirim ke Analytics + Crashlytics, simpan salinan lokal untuk ringkasan di layar |
| `LocalTelemetry` | `Firebase.apps` kosong (unit test) | simpan di memori saja, tanpa pemanggilan channel platform |

Pemilihan ada di `telemetryProvider`. Pemanggil di `main.dart`, `routes.dart`,
`notes_page.dart`, `note_detail_page.dart`, dan `settings_page.dart` tidak tahu
implementasi mana yang aktif.

Antarmuka juga turunan `Listenable` supaya kartu ringkasan di halaman Pengaturan
ikut berubah saat ada peristiwa baru. Sebelum itu, kartu menampilkan angka basi
sampai tab dibuka ulang.

## 5. Keterbatasan yang harus dinyatakan

1. Yang dilaporkan sebagai bukti adalah **pengiriman** data, bukan analisis tren.
   Angka crash-free users dan retensi baru bermakna setelah ada beberapa tester
   menjalankan build.
2. Riwayat di layar hanya salinan sesi ini di perangkat, bukan data lintas
   perangkat. Sumber kebenaran lintas perangkat adalah dashboard Firebase.
3. Pengujian hanya di emulator, bukan perangkat fisik.
4. Penyensoran bekerja pada pola email dan token panjang. Pesan kesalahan yang
   memuat data sensitif dalam bentuk lain tidak tertangkap otomatis, sehingga
   pesan kesalahan tetap tidak boleh memuat isi catatan.
