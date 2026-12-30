# Laporan Praktikum MoneyTrack — Pertemuan 4

## 1. Screenshot Fitur Inti Transaksi

| Form Expense (Rp 100.000) | Detail Transaksi | Form Refund (Pre-filled) |
| :---: | :---: | :---: |
| ![Form Expense](screenshots/p4_form_expense.png) | ![Detail Transaksi](screenshots/p4_detail.png) | ![Form Refund](screenshots/p4_form_refund.png) |

| Validasi Over-Refund (Rp 120.000) | Form Transfer (BCA ke cash) | Akun Setelah Transfer |
| :---: | :---: | :---: |
| ![Over-Refund Error](screenshots/p4_over_refund_error.png) | ![Form Transfer](screenshots/p4_form_transfer.png) | ![Akun Setelah Transfer](screenshots/p4_accounts_after_transfer.png) |

## 2. Bukti Skenario Net Expense (Expense Rp 100.000 - Refund Rp 30.000 = Rp 70.000)

![List Transaksi dan Summary Net Expense](screenshots/p4_list_summary.png)

- Pengeluaran awal: **Rp 100.000** (akun **BCA**, kategori **Makan & Minum**).
- Uji validasi over-refund: input **Rp 120.000** ditolak dengan pesan `Total refund (Rp 120000) melebihi pengeluaran asal (Rp 100000)`.
- Refund valid: **Rp 30.000** tertaut ke pengeluaran asal.
- Hasil ringkasan (*summary*): **Pengeluaran bersih Rp 70 rb** (Selisih **-Rp 70 rb**).
- Uji transfer: **Rp 50.000** dari **BCA** ke **cash** menghasilkan saldo **BCA Rp 4.880.000**, **cash Rp 50.000**, dan **Total Saldo tetap Rp 4.930.000**.

## 3. Mengapa Transfer Disimpan sebagai 1 Baris, Bukan 2?

Menyimpan transaksi transfer sebagai **1 baris** (dengan `account_id` sebagai akun sumber dan `destination_account_id` sebagai akun tujuan) jauh lebih aman dibanding memecahnya menjadi 2 baris terpisah (satu pengeluaran di akun asal dan satu pemasukan di akun tujuan).

Alasan utamanya adalah **integritas data dan atomicity**. Dalam satu baris, perpindahan dana direpresentasikan sebagai satu fakta tunggal di database: uang tidak hilang dan tidak bertambah, hanya berpindah tempat. Query ringkasan bulanan (*Pemasukan*, *Pengeluaran*, dan *Selisih*) juga jauh lebih sederhana dan akurat karena baris bertipe `transfer` cukup dikecualikan dari perhitungan arus kas, sementara kalkulator saldo akun tetap mengurangi saldo `account_id` dan menambah saldo `destination_account_id`.

Sebaliknya, pendekatan **2 baris** rawan menimbulkan **partial-write bug** dan **ketidaksinkronan data**. Contoh konkretnya: saat user melakukan transfer `Rp 50.000` dari `BCA` ke `cash`, aplikasi berhasil menyimpan baris pertama (`BCA -50.000`), tetapi gagal menyimpan baris kedua (`cash +50.000`) karena error validasi, aplikasi crash, atau perangkat mati mendadak. Akibatnya, `Rp 50.000` seolah "menguap"—saldo `BCA` berkurang tetapi saldo `cash` tidak bertambah, dan total saldo workspace ikut turun padahal tidak ada uang yang dibelanjakan. Bug serupa juga terjadi saat user menghapus atau mengedit nominal salah satu sisi transfer: jika kode lupa memperbarui baris pasangannya, nominal di kedua akun menjadi tidak cocok (misalnya `BCA -50.000` tetapi `cash +30.000`). Dengan model 1 baris, perubahan dan penghapusan transaksi selalu konsisten di kedua akun sekaligus.
