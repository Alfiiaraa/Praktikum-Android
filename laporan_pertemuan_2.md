# Laporan Praktikum MoneyTrack — Pertemuan 2

## 1. Screenshot Alur Aplikasi

| Welcome | Buat Profil | Buat PIN |
| :---: | :---: | :---: |
| ![p2_welcome.png](screenshots/p2_welcome.png) | ![p2_create_profile.png](screenshots/p2_create_profile.png) | ![p2_pin_setup.png](screenshots/p2_pin_setup.png) |

| Buat Workspace | PIN Unlock | Home + Switcher |
| :---: | :---: | :---: |
| ![p2_create_workspace.png](screenshots/p2_create_workspace.png) | ![p2_pin_unlock.png](screenshots/p2_pin_unlock.png) | ![p2_home_switcher.png](screenshots/p2_home_switcher.png) |

| Profil + Biometrik |
| :---: |
| ![p2_profile.png](screenshots/p2_profile.png) |

## 2. Screenshot Verifikasi Hash PIN di Database (`app_profiles.pin_hash`)

![db_pin_hash.png](screenshots/db_pin_hash.png)

Output di atas membuktikan bahwa PIN tidak disimpan sebagai *plaintext*, melainkan sebagai nilai hash SHA-256 sepanjang 64 karakter hex beserta `pin_salt` acak dalam format base64.

## 3. Mengapa Salt Unik per User Penting, Padahal PIN-nya Sama?

Salt adalah deretan byte acak yang digabungkan ke PIN sebelum diproses dengan algoritma hash SHA-256. Tanpa salt, dua pengguna yang memilih PIN sama—misalnya `123456`—akan menghasilkan nilai hash yang persis identik di dalam database. Kondisi ini sangat berisiko karena penyerang dapat langsung mengetahui akun mana saja yang memakai PIN lemah, sekaligus memudahkan pencocokan massal menggunakan *rainbow table*, yaitu tabel yang berisi jutaan pasangan PIN dan nilai hash-nya yang telah dihitung sebelumnya.

Dengan membuat salt unik secara kriptografis untuk setiap pengguna melalui `Random.secure()`, input yang di-hash berubah dari sekadar `123456` menjadi `salt:123456`. Hasilnya, meskipun dua pengguna memakai PIN yang sama persis, nilai `pin_hash` mereka di tabel `app_profiles` akan berbeda total. Strategi ini membuat *rainbow table* menjadi tidak efektif karena penyerang terpaksa melakukan percobaan *brute-force* secara terpisah untuk setiap akun.

Selain itu, menyimpan `pin_salt` berdampingan dengan `pin_hash` di database tetap aman. Tujuan utama salt bukanlah merahasiakan nilai acaknya, melainkan menjamin setiap hash bersifat unik, tahan terhadap serangan pra-komputasi, serta mencegah kebocoran pola PIN antar pengguna.