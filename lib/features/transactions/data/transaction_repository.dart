import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/transaction_type.dart';
import '../domain/transaction_validator.dart';

class TransactionException implements Exception {
  final String message;
  TransactionException(this.message);
  @override
  String toString() => message;
}

class TransactionRepository {
  final AppDatabase _db;
  TransactionRepository(this._db);

  // -----------------------------------------
  // QUERY
  // -----------------------------------------

  /// Stream transaksi aktif (belum dihapus) per workspace.
  Stream<List<Transaction>> watchByWorkspace(
    String workspaceId, {
    DateTime? from,
    DateTime? to,
    String? accountId,
    String? categoryId,
    String? type,
  }) {
    final q = _db.select(_db.transactions)
      ..where(
        (t) => t.workspaceId.equals(workspaceId) & t.deletedAt.isNull(),
      );

    if (from != null) {
      q.where((t) => t.transactionDate.isBiggerOrEqualValue(from));
    }
    if (to != null) {
      q.where((t) => t.transactionDate.isSmallerOrEqualValue(to));
    }
    if (accountId != null) {
      q.where(
        (t) =>
            t.accountId.equals(accountId) |
            t.destinationAccountId.equals(accountId),
      );
    }
    if (categoryId != null) {
      q.where((t) => t.categoryId.equals(categoryId));
    }
    if (type != null) {
      q.where((t) => t.transactionType.equals(type));
    }

    q.orderBy([
      (t) => OrderingTerm.desc(t.transactionDate),
      (t) => OrderingTerm.desc(t.createdAt),
    ]);

    return q.watch();
  }

  Future<Transaction?> findById(String id) =>
      (_db.select(_db.transactions)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  /// Total refund yang sudah tercatat untuk expense tertentu.
  Future<int> sumRefundsFor(String expenseId) async {
    final sumExpr = _db.transactions.amount.sum();
    final query = _db.selectOnly(_db.transactions)
      ..addColumns([sumExpr])
      ..where(
        _db.transactions.linkedTransactionId.equals(expenseId) &
            _db.transactions.transactionType.equals(TransactionType.refund) &
            _db.transactions.deletedAt.isNull(),
      );
    final result = await query.map((row) => row.read(sumExpr)).getSingle();
    return result ?? 0;
  }

  // -----------------------------------------
  // CREATE
  // -----------------------------------------

  Future<String> create({
    required String workspaceId,
    required String accountId,
    String? destinationAccountId,
    String? categoryId,
    required String type,
    required int amount,
    required DateTime date,
    String? description,
    String? linkedTransactionId,
    List<String> tagIds = const [],
  }) async {
    // 1. Domain validation
    final err = TransactionValidator.validate(
      type: type,
      amount: amount,
      accountId: accountId,
      destinationAccountId: destinationAccountId,
      categoryId: categoryId,
      linkedTransactionId: linkedTransactionId,
    );
    if (err != null) throw TransactionException(err);

    // 2. Validasi refund terhadap transaksi asal
    if (type == TransactionType.refund) {
      final original = await findById(linkedTransactionId!);
      if (original == null) {
        throw TransactionException('Transaksi asal tidak ditemukan');
      }
      final existingRefunds = await sumRefundsFor(linkedTransactionId);
      final refundErr = TransactionValidator.validateRefund(
        refundAmount: amount,
        originalExpenseAmount: original.amount,
        existingRefundsTotal: existingRefunds,
        originalType: original.transactionType,
        originalDeleted: original.deletedAt != null,
      );
      if (refundErr != null) throw TransactionException(refundErr);
    }

    // 3. Insert atomic (transaksi + tag links)
    final id = const Uuid().v4();
    final now = DateTime.now();

    await _db.transaction(() async {
      await _db.into(_db.transactions).insert(
            TransactionsCompanion.insert(
              id: id,
              workspaceId: workspaceId,
              accountId: accountId,
              destinationAccountId: Value(
                TransactionType.needsDestination(type)
                    ? destinationAccountId
                    : null,
              ),
              categoryId: Value(categoryId),
              transactionType: type,
              amount: amount,
              transactionDate: date,
              description: Value(
                description?.trim().isEmpty ?? true ? null : description!.trim(),
              ),
              linkedTransactionId: Value(linkedTransactionId),
              createdAt: now,
              updatedAt: now,
            ),
          );

      if (tagIds.isNotEmpty) {
        for (final tagId in tagIds) {
          await _db.into(_db.transactionTagLinks).insert(
                TransactionTagLinksCompanion.insert(
                  transactionId: id,
                  tagId: tagId,
                ),
              );
        }
      }
    });

    return id;
  }

  // -----------------------------------------
  // UPDATE
  // -----------------------------------------

  Future<void> update({
    required String id,
    required int amount,
    required DateTime date,
    String? description,
    String? categoryId,
  }) async {
    if (amount <= 0) {
      throw TransactionException('Nominal harus lebih dari Rp 0');
    }
    await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        amount: Value(amount),
        transactionDate: Value(date),
        description: Value(
          description?.trim().isEmpty ?? true ? null : description!.trim(),
        ),
        categoryId: Value(categoryId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // -----------------------------------------
  // SOFT DELETE
  // -----------------------------------------

  Future<void> softDelete(String id) async {
    await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        deletedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> restore(String id) async {
    await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // -----------------------------------------
  // HELPER untuk P5 (budget) & P7 (report)
  // -----------------------------------------

  Future<List<Transaction>> forCategoryPeriod({
    required String workspaceId,
    required String categoryId,
    required DateTime from,
    required DateTime to,
  }) async {
    return (_db.select(_db.transactions)
          ..where(
            (t) =>
                t.workspaceId.equals(workspaceId) &
                t.categoryId.equals(categoryId) &
                t.deletedAt.isNull() &
                t.transactionDate.isBiggerOrEqualValue(from) &
                t.transactionDate.isSmallerOrEqualValue(to),
          ))
        .get();
  }
}

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(ref.read(appDatabaseProvider));
});