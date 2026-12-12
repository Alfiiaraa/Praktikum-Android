# Catatan Telaah Kode Drift (`app_database.g.dart`)

## 1. Apa perbedaan `AppProfile` (data class) dengan `AppProfilesCompanion`?

- **`AppProfile` (data class):** Merepresentasikan satu baris data utuh hasil pembacaan (`SELECT`) dari tabel `app_profiles`. Sifatnya *read-only* dan setiap field-nya langsung menyimpan tipe data asli (`String id`, `String displayName`, `String? pinHash`, `String? pinSalt`, `DateTime createdAt`).
- **`AppProfilesCompanion`:** Kelas khusus untuk operasi menulis ke database (`INSERT` dan `UPDATE`). Setiap field di dalamnya dibungkus dengan `Value<T>` (nilai default-nya `Value.absent()`), sehingga mendukung pengisian sebagian kolom (*partial insert/update*) tanpa harus mengisi seluruh kolom tabel.

## 2. Kapan kita pakai `Value()` dalam Companion?

`Value()` digunakan saat kita ingin **menetapkan nilai secara eksplisit** pada field di dalam `Companion`, terutama pada kondisi berikut:
1. Saat menggunakan **`Companion.insert(...)`** untuk kolom yang sifatnya *nullable* atau memiliki *default value* (contoh di `seed.dart`: `icon: Value(cat.icon)` dan `isSystem: const Value(true)`).
2. Saat melakukan **`UPDATE`** menggunakan konstruktor `AppProfilesCompanion(...)` agar hanya kolom yang dibungkus `Value(...)` yang diperbarui di database, sedangkan kolom lain yang dibiarkan `Value.absent()` tidak ikut berubah.
3. Saat ingin mengosongkan kolom *nullable* secara eksplisit dengan `const Value(null)`.

## 3. Mengapa `.g.dart` tidak boleh diedit manual?

File `.g.dart` adalah file hasil *code generation* otomatis dari `build_runner` (`drift_dev`). Jika diedit manual:
- Semua perubahan manual **akan langsung hilang/tertimpa** ketika `dart run build_runner build --delete-conflicting-outputs` dijalankan ulang di pertemuan berikutnya.
- Kode di dalamnya kompleks dan saling terhubung dengan internal generator Drift, sehingga perubahan manual sangat rawan menyebabkan error kompilasi atau bug query.