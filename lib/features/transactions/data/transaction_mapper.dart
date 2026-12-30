import '../../../core/database/app_database.dart' as db;
import '../domain/transaction_entry.dart';

/// Mapper: Drift Transaction → domain TransactionEntry.
class TransactionMapper {
  TransactionMapper._();

  static TransactionEntry toEntry(db.Transaction row) {
    return TransactionEntry(
      id: row.id,
      accountId: row.accountId,
      destinationAccountId: row.destinationAccountId,
      type: row.transactionType,
      amount: row.amount,
      isDeleted: row.deletedAt != null,
    );
  }

  static List<TransactionEntry> toEntries(List<db.Transaction> rows) =>
      rows.map(toEntry).toList();
}