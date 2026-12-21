import '../../transactions/domain/transaction_entry.dart';

/// Kalkulator saldo akun (pure domain logic).
/// - Semua nominal dalam integer rupiah (tidak ada floating point)
/// - Transfer mengurangi sumber dan menambah tujuan
/// - Refund menambah saldo (karena mengurangi expense)
/// - Transaksi yang di-soft-delete tidak dihitung
class BalanceCalculator {
  BalanceCalculator._();

  /// Hitung saldo terkini sebuah akun.
  static int compute({
    required String accountId,
    required int openingBalance,
    required List<TransactionEntry> entries,
  }) {
    var balance = openingBalance;

    for (final e in entries) {
      if (e.isDeleted) continue;

      switch (e.type) {
        case 'income':
        case 'refund':
        case 'adjustment':
          if (e.accountId == accountId) balance += e.amount;
          break;

        case 'expense':
          if (e.accountId == accountId) balance -= e.amount;
          break;

        case 'transfer':
          if (e.accountId == accountId) {
            balance -= e.amount; // keluar dari sumber
          }
          if (e.destinationAccountId == accountId) {
            balance += e.amount; // masuk ke tujuan
          }
          break;
      }
    }

    return balance;
  }

  /// Hitung total saldo dari semua akun aktif.
  /// Transfer tidak mengubah total (in-out cancel).
  static int computeTotal({
    required Map<String, int> openingBalances,
    required List<TransactionEntry> entries,
  }) {
    var total = 0;
    for (final opening in openingBalances.values) {
      total += opening;
    }
    for (final e in entries) {
      if (e.isDeleted) continue;
      switch (e.type) {
        case 'income':
        case 'refund':
        case 'adjustment':
          total += e.amount;
          break;
        case 'expense':
          total -= e.amount;
          break;
        case 'transfer':
          break;
      }
    }
    return total;
  }
}