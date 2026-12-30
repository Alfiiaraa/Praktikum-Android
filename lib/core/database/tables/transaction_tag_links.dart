import 'package:drift/drift.dart';

/// Relasi many-to-many transaksi ↔ tag.
/// Primary key gabungan (transactionId, tagId).
class TransactionTagLinks extends Table {
  TextColumn get transactionId => text()();
  TextColumn get tagId => text()();

  @override
  Set<Column> get primaryKey => {transactionId, tagId};
}