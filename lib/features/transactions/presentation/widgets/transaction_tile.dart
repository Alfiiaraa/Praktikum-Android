import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../categories/domain/category_colors.dart';
import '../../../categories/domain/category_icons.dart';
import '../../domain/transaction_type.dart';

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final Category? category;
  final Account? sourceAccount;
  final Account? destinationAccount;
  final VoidCallback onTap;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.category,
    this.sourceAccount,
    this.destinationAccount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = CategoryColors.fromValue(category?.color);
    final icon = _iconFor(transaction.transactionType, category);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _title(),
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_accountText()} • ${_date()}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _amountText(),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: _amountColor(theme),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _title() {
    if (transaction.description?.isNotEmpty == true) {
      return transaction.description!;
    }
    if (category != null) return category!.name;
    return TransactionType.label(transaction.transactionType);
  }

  String _accountText() {
    final src = sourceAccount?.name ?? '?';
    if (transaction.transactionType == TransactionType.transfer) {
      return '$src → ${destinationAccount?.name ?? '?'}';
    }
    return src;
  }

  String _date() {
    final now = DateTime.now();
    final d = transaction.transactionDate;
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return 'Hari ini';
    }
    return DateFormat('d MMM yyyy').format(d);
  }

  String _amountText() {
    final amt = CurrencyFormatter.format(transaction.amount.abs());
    switch (transaction.transactionType) {
      case TransactionType.income:
        return '+$amt';
      case TransactionType.expense:
        return '-$amt';
      case TransactionType.refund:
        return '↺ $amt';
      case TransactionType.transfer:
        return amt;
      case TransactionType.adjustment:
        return transaction.amount >= 0 ? '+$amt' : '-$amt';
      default:
        return amt;
    }
  }

  Color? _amountColor(ThemeData theme) {
    switch (transaction.transactionType) {
      case TransactionType.income:
      case TransactionType.refund:
        return theme.colorScheme.primary;
      case TransactionType.expense:
        return theme.colorScheme.error;
      case TransactionType.adjustment:
        return transaction.amount >= 0
            ? theme.colorScheme.primary
            : theme.colorScheme.error;
      default:
        return null;
    }
  }

  IconData _iconFor(String type, Category? cat) {
    switch (type) {
      case TransactionType.transfer:
        return Icons.swap_horiz;
      case TransactionType.refund:
        return Icons.replay;
      case TransactionType.adjustment:
        return Icons.tune;
      default:
        return CategoryIcons.fromName(cat?.icon);
    }
  }
}