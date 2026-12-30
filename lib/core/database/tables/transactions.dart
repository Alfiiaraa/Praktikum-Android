import 'package:drift/drift.dart';

/// Transaksi keuangan.
/// Blueprint §9 kolom inti:
/// id, workspace_id, account_id, destination_account_id, category_id,
/// transaction_type, amount, transaction_date, description, status,
/// linked_transaction_id, timestamps, deleted_at.
///
/// Aturan penting:
/// - amount SELALU positif (int rupiah utuh) — tanda +/- ditentukan oleh type
/// - transfer: account_id (sumber) → destination_account_id (tujuan)
/// - refund: linked_transaction_id WAJIB menunjuk ke expense asal
/// - deleted_at: soft delete, jangan hard delete
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get workspaceId => text()();
  TextColumn get accountId => text()();

  /// Hanya diisi untuk type='transfer'.
  TextColumn get destinationAccountId => text().nullable()();

  /// Wajib untuk income & expense; opsional untuk transfer/adjustment.
  TextColumn get categoryId => text().nullable()();

  /// 'income' | 'expense' | 'transfer' | 'refund' | 'adjustment'
  TextColumn get transactionType => text()();

  /// Selalu > 0. Tanda +/- ditentukan oleh transaction_type.
  IntColumn get amount => integer()();

  DateTimeColumn get transactionDate => dateTime()();

  TextColumn get description => text().nullable()();

  /// 'posted' (default) | 'pending' (future) | 'voided' (future)
  TextColumn get status =>
      text().withDefault(const Constant('posted'))();

  /// Refund: menunjuk ke ID expense asal.
  TextColumn get linkedTransactionId => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  /// NULL = aktif. Tanggal = di-soft-delete.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}