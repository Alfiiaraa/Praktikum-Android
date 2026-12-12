# Laporan Praktikum MoneyTrack â€” Pertemuan 1

## 1. Screenshot 5 Tab Navigasi

| Tab Home | Tab Transaksi | Tab Anggaran |
| :---: | :---: | :---: |
| ![Screenshot](screenshots/tab_home.png) | ![Screenshot](screenshots/tab_transaksi.png) | ![Screenshot](screenshots/tab_anggaran.png) |

| Tab Laporan | Tab Profil |
| :---: | :---: |
| ![Screenshot](screenshots/tab_laporan.png) | ![Screenshot](screenshots/tab_profil.png) |

## 2. Screenshot DB Smoke Test PASSED

![Screenshot](screenshots/smoke_test_passed.png)

## 3. Mengapa Clean Architecture Memisahkan Domain dari Presentation?

Dalam Clean Architecture, pemisahan antara layer `domain` dan `presentation` bertujuan menjaga logika bisnis aplikasi tetap murni dan independen dari antarmuka pengguna (UI). Layer `domain` hanya berisi *entity* serta aturan bisnis inti menggunakan pure Dart tanpa mengimpor `package:flutter/...`. Sementara itu, layer `presentation` bertugas menangani tampilan widget, interaksi pengguna, dan state UI melalui Riverpod.

Pemisahan ini memberikan tiga keuntungan utama. Pertama, *testability*: logika bisnis di `domain` dapat diuji lewat *unit test* secara sangat cepat tanpa perlu menjalankan emulator atau merender widget Flutter. Kedua, *maintainability*: perubahan desain UI, tema, atau navigasi di `presentation` tidak akan merusak atau memaksa perubahan pada aturan bisnis di `domain`, begitu pula sebaliknya. Ketiga, kode menjadi lebih terstruktur, mudah dibaca oleh tim, dan siap dikembangkan untuk fitur baru di pertemuan berikutnya tanpa saling tumpang tindih ketergantungan.
