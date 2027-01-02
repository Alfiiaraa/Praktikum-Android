import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/database/app_database.dart';
import '../../profile/presentation/auth_provider.dart';
import '../../transactions/data/transaction_mapper.dart';
import '../../transactions/data/transaction_repository.dart';
import '../data/account_repository.dart';
import '../domain/balance_calculator.dart';

/// Data account + saldo terkini (sudah dihitung).
class AccountWithBalance {
  final Account account;
  final int balance;
  const AccountWithBalance(this.account, this.balance);
}

/// Stream akun aktif + saldo terkini (reaktif terhadap perubahan akun & transaksi).
final accountsWithBalanceProvider =
    StreamProvider.autoDispose<List<AccountWithBalance>>((ref) {
  final workspace = ref.watch(sessionProvider.select((s) => s.activeWorkspace));
  if (workspace == null) {
    return Stream.value(const <AccountWithBalance>[]);
  }

  final accountRepo = ref.read(accountRepositoryProvider);
  final txRepo = ref.read(transactionRepositoryProvider);

  return Rx.combineLatest2<List<Account>, List<Transaction>,
      List<AccountWithBalance>>(
    accountRepo.watchActive(workspace.id),
    txRepo.watchByWorkspace(workspace.id),
    (accounts, allTx) {
      final entries = TransactionMapper.toEntries(allTx);

      return accounts.map((a) {
        final balance = BalanceCalculator.compute(
          accountId: a.id,
          openingBalance: a.openingBalance,
          entries: entries,
        );
        return AccountWithBalance(a, balance);
      }).toList();
    },
  );
});

/// Total saldo seluruh akun aktif.
final totalBalanceProvider = Provider.autoDispose<int>((ref) {
  final list = ref.watch(accountsWithBalanceProvider).value ?? [];
  return list.fold(0, (s, ab) => s + ab.balance);
});