import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../profile/presentation/auth_provider.dart';
import '../data/transaction_repository.dart';
import '../domain/transaction_type.dart';

/// Filter transaksi aktif.
class TransactionFilter {
  final DateTime? from;
  final DateTime? to;
  final String? accountId;
  final String? categoryId;
  final String? type;

  const TransactionFilter({
    this.from,
    this.to,
    this.accountId,
    this.categoryId,
    this.type,
  });

  TransactionFilter copyWith({
    DateTime? from,
    DateTime? to,
    String? accountId,
    String? categoryId,
    String? type,
    bool clearFrom = false,
    bool clearTo = false,
    bool clearAccount = false,
    bool clearCategory = false,
    bool clearType = false,
  }) {
    return TransactionFilter(
      from: clearFrom ? null : (from ?? this.from),
      to: clearTo ? null : (to ?? this.to),
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      type: clearType ? null : (type ?? this.type),
    );
  }

  bool get hasActiveFilter =>
      from != null ||
      to != null ||
      accountId != null ||
      categoryId != null ||
      type != null;

  Map<String, dynamic> toJson() => {
        'from': from?.toIso8601String(),
        'to': to?.toIso8601String(),
        'accountId': accountId,
        'categoryId': categoryId,
        'type': type,
      };

  factory TransactionFilter.fromJson(Map<String, dynamic> json) {
    return TransactionFilter(
      from: json['from'] != null ? DateTime.tryParse(json['from'] as String) : null,
      to: json['to'] != null ? DateTime.tryParse(json['to'] as String) : null,
      accountId: json['accountId'] as String?,
      categoryId: json['categoryId'] as String?,
      type: json['type'] as String?,
    );
  }
}

class TransactionFilterNotifier extends Notifier<TransactionFilter> {
  static const _prefsKey = 'tx_filter_v1';
  bool _loaded = false;

  @override
  TransactionFilter build() {
    if (!_loaded) {
      _loaded = true;
      _loadFromPrefs();
    }
    return const TransactionFilter();
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      state = TransactionFilter.fromJson(map);
    } catch (_) {
      // Abaikan jika data tersimpan tidak valid
    }
  }

  Future<void> _saveToPrefs(TransactionFilter filter) async {
    final prefs = await SharedPreferences.getInstance();
    if (!filter.hasActiveFilter) {
      await prefs.remove(_prefsKey);
    } else {
      await prefs.setString(_prefsKey, jsonEncode(filter.toJson()));
    }
  }

  void setFilter(TransactionFilter filter) {
    state = filter;
    _saveToPrefs(filter);
  }

  void reset() {
    state = const TransactionFilter();
    _saveToPrefs(const TransactionFilter());
  }
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterNotifier, TransactionFilter>(
  TransactionFilterNotifier.new,
);

final transactionsProvider =
    StreamProvider.autoDispose<List<Transaction>>((ref) {
  final workspace = ref.watch(sessionProvider.select((s) => s.activeWorkspace));
  final filter = ref.watch(transactionFilterProvider);
  if (workspace == null) return Stream.value(const []);

  return ref.read(transactionRepositoryProvider).watchByWorkspace(
        workspace.id,
        from: filter.from,
        to: filter.to,
        accountId: filter.accountId,
        categoryId: filter.categoryId,
        type: filter.type,
      );
});

/// Summary di atas list transaksi.
class TransactionSummary {
  final int totalIncome;
  final int totalExpense;
  final int totalRefund;

  /// Expense bersih = totalExpense - totalRefund.
  int get netExpense => totalExpense - totalRefund;

  const TransactionSummary({
    this.totalIncome = 0,
    this.totalExpense = 0,
    this.totalRefund = 0,
  });

  factory TransactionSummary.from(List<Transaction> list) {
    var inc = 0, exp = 0, ref = 0;
    for (final t in list) {
      switch (t.transactionType) {
        case TransactionType.income:
          inc += t.amount;
          break;
        case TransactionType.expense:
          exp += t.amount;
          break;
        case TransactionType.refund:
          ref += t.amount;
          break;
        // transfer & adjustment tidak masuk summary
      }
    }
    return TransactionSummary(
      totalIncome: inc,
      totalExpense: exp,
      totalRefund: ref,
    );
  }
}

final transactionSummaryProvider =
    Provider.autoDispose<TransactionSummary>((ref) {
  final list = ref.watch(transactionsProvider).value ?? [];
  return TransactionSummary.from(list);
});