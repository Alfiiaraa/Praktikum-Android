/// Konstanta tipe transaksi — sama dengan nilai di DB.
class TransactionType {
  TransactionType._();

  static const String income = 'income';
  static const String expense = 'expense';
  static const String transfer = 'transfer';
  static const String refund = 'refund';
  static const String adjustment = 'adjustment';

  static const List<String> all = [
    income,
    expense,
    transfer,
    refund,
    adjustment,
  ];

  /// Tipe yang butuh kategori (income/expense).
  static bool needsCategory(String type) => type == income || type == expense;

  /// Tipe yang butuh destination account.
  static bool needsDestination(String type) => type == transfer;

  /// Tipe yang butuh linked_transaction_id.
  static bool needsLink(String type) => type == refund;

  static String label(String type) {
    switch (type) {
      case income:
        return 'Pemasukan';
      case expense:
        return 'Pengeluaran';
      case transfer:
        return 'Transfer';
      case refund:
        return 'Refund';
      case adjustment:
        return 'Penyesuaian';
      default:
        return type;
    }
  }
}