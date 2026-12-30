import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneytrack/core/database/app_database.dart';
import 'package:moneytrack/features/transactions/data/transaction_repository.dart';
import 'package:moneytrack/features/transactions/domain/transaction_type.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository repo;
  late String wsId;
  late String accA;
  late String accB;
  late String catExpense;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = TransactionRepository(db);

    wsId = 'ws1';
    accA = 'accA';
    accB = 'accB';
    catExpense = 'catExp';

    await db.into(db.workspaces).insert(WorkspacesCompanion.insert(
          id: wsId,
          name: 'Test',
          type: 'personal',
          ownerProfileId: 'p1',
          createdAt: DateTime.now(),
        ));
    await db.into(db.accounts).insert(AccountsCompanion.insert(
          id: accA,
          workspaceId: wsId,
          name: 'A',
          type: 'bank',
          openingBalance: const Value(100000),
          createdAt: DateTime.now(),
        ));
    await db.into(db.accounts).insert(AccountsCompanion.insert(
          id: accB,
          workspaceId: wsId,
          name: 'B',
          type: 'cash',
          openingBalance: const Value(0),
          createdAt: DateTime.now(),
        ));
    await db.into(db.categories).insert(CategoriesCompanion.insert(
          id: catExpense,
          workspaceId: wsId,
          name: 'Makan',
          type: 'expense',
          createdAt: DateTime.now(),
        ));
  });

  tearDown(() async {
    await db.close();
  });

  test('create income berhasil', () async {
    final id = await repo.create(
      workspaceId: wsId,
      accountId: accA,
      type: TransactionType.income,
      amount: 50000,
      date: DateTime.now(),
      categoryId: catExpense,
    );
    expect(id, isNotEmpty);
  });

  test('create amount 0 ditolak', () async {
    expect(
      () => repo.create(
        workspaceId: wsId,
        accountId: accA,
        type: TransactionType.expense,
        amount: 0,
        date: DateTime.now(),
        categoryId: catExpense,
      ),
      throwsA(isA<TransactionException>()),
    );
  });

  test('transfer tanpa destination ditolak', () async {
    expect(
      () => repo.create(
        workspaceId: wsId,
        accountId: accA,
        type: TransactionType.transfer,
        amount: 10000,
        date: DateTime.now(),
      ),
      throwsA(isA<TransactionException>()),
    );
  });

  test('transfer source == destination ditolak', () async {
    expect(
      () => repo.create(
        workspaceId: wsId,
        accountId: accA,
        destinationAccountId: accA,
        type: TransactionType.transfer,
        amount: 10000,
        date: DateTime.now(),
      ),
      throwsA(isA<TransactionException>()),
    );
  });

  test('expense tanpa kategori ditolak', () async {
    expect(
      () => repo.create(
        workspaceId: wsId,
        accountId: accA,
        type: TransactionType.expense,
        amount: 10000,
        date: DateTime.now(),
      ),
      throwsA(isA<TransactionException>()),
    );
  });

  test('refund tanpa linked ditolak', () async {
    expect(
      () => repo.create(
        workspaceId: wsId,
        accountId: accA,
        type: TransactionType.refund,
        amount: 5000,
        date: DateTime.now(),
        categoryId: catExpense,
      ),
      throwsA(isA<TransactionException>()),
    );
  });

  test('refund melebihi expense asal ditolak', () async {
    final expenseId = await repo.create(
      workspaceId: wsId,
      accountId: accA,
      type: TransactionType.expense,
      amount: 10000,
      date: DateTime.now(),
      categoryId: catExpense,
    );

    expect(
      () => repo.create(
        workspaceId: wsId,
        accountId: accA,
        type: TransactionType.refund,
        amount: 15000,
        date: DateTime.now(),
        categoryId: catExpense,
        linkedTransactionId: expenseId,
      ),
      throwsA(isA<TransactionException>()),
    );
  });

  test('refund parsial berhasil', () async {
    final expenseId = await repo.create(
      workspaceId: wsId,
      accountId: accA,
      type: TransactionType.expense,
      amount: 50000,
      date: DateTime.now(),
      categoryId: catExpense,
    );
    final refundId = await repo.create(
      workspaceId: wsId,
      accountId: accA,
      type: TransactionType.refund,
      amount: 20000,
      date: DateTime.now(),
      categoryId: catExpense,
      linkedTransactionId: expenseId,
    );
    expect(refundId, isNotEmpty);
    expect(await repo.sumRefundsFor(expenseId), 20000);
  });

  test('soft delete menyembunyikan dari stream', () async {
    final id = await repo.create(
      workspaceId: wsId,
      accountId: accA,
      type: TransactionType.income,
      amount: 100,
      date: DateTime.now(),
      categoryId: catExpense,
    );
    await repo.softDelete(id);
    final all = await repo.watchByWorkspace(wsId).first;
    expect(all.any((t) => t.id == id), false);
  });
}