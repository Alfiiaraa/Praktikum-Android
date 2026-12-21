# Laporan Praktikum MoneyTrack — Pertemuan 3

## 1. Screenshot Akun, Kategori & Tag

| Akun Kosong | Form Akun Baru | Daftar Akun + Total Saldo |
| :---: | :---: | :---: |
| ![p3_account_empty.png](screenshots/p3_account_empty.png) | ![p3_account_form.png](screenshots/p3_account_form.png) | ![p3_account_list.png](screenshots/p3_account_list.png) |

| Kategori Pengeluaran | Kategori Pemasukan | Form Kategori Baru |
| :---: | :---: | :---: |
| ![p3_category_expense.png](screenshots/p3_category_expense.png) | ![p3_category_income.png](screenshots/p3_category_income.png) | ![p3_category_form.png](screenshots/p3_category_form.png) |

| Kategori Custom | Dialog Tag Baru | Kelola Tag |
| :---: | :---: | :---: |
| ![p3_category_custom.png](screenshots/p3_category_custom.png) | ![p3_tag_dialog.png](screenshots/p3_tag_dialog.png) | ![p3_tag_list.png](screenshots/p3_tag_list.png) |

## 2. Bukti Rupiah Input Formatter (Incremental)

| Ketik `1` | Ketik `12` | Ketik `1200` | Ketik `12000` |
| :---: | :---: | :---: | :---: |
| ![p3_fmt_1.png](screenshots/p3_fmt_1.png) | ![p3_fmt_12.png](screenshots/p3_fmt_12.png) | ![p3_fmt_1200.png](screenshots/p3_fmt_1200.png) | ![p3_fmt_12000.png](screenshots/p3_fmt_12000.png) |

## 3. Mengapa Kategori Sistem (`is_system = true`) Tidak Boleh Dihapus?

Kategori sistem seperti Makan & Minum, Transportasi, Tagihan, Gaji, dan Lain-lain merupakan fondasi klasifikasi keuangan bawaan pada setiap workspace di MoneyTrack. Jika kategori dengan penanda `is_system = true` diizinkan untuk dihapus secara permanen, ada tiga risiko besar yang langsung mengganggu integritas data dan keakuratan laporan pada Pertemuan 7.

Pertama, dari sisi integritas referensial, setiap transaksi yang sudah dicatat oleh pengguna merujuk ke ID kategori tertentu. Menghapus kategori sistem akan menciptakan data yatim (*orphan data*), sehingga histori transaksi kehilangan konteks jenis pemasukan atau pengeluarannya. Kedua, pada Pertemuan 7 seluruh laporan keuangan—seperti ringkasan pengeluaran per kategori, grafik komposisi anggaran, serta perbandingan tren antar bulan—bergantung pada pengelompokan (*grouping*) kategori yang konsisten. Jika kategori dasar dapat dihapus, total nominal pada grafik bisa tidak cocok dengan total saldo riil atau menyebabkan kategori penting tiba-tiba hilang dari perbandingan lintas periode. Ketiga, kategori "Lain-lain" berperan sebagai penampung standar (*fallback*) untuk transaksi umum. Oleh karena itu, validasi larangan hapus dan ubah wajib ditegakkan di lapisan *repository* (`CategoryRepository`), bukan hanya menonaktifkan tombol di UI, agar perlindungan data tidak dapat dilewati dari jalur kode lain.