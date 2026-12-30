import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router/app_router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_formatter.dart';
import '../data/transaction_repository.dart';
import '../domain/transaction_type.dart';
import 'transaction_provider.dart';

class TransactionDetailScreen extends ConsumerWidget {
  final String id;
  const TransactionDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Transaction?>(
      future: ref.read(transactionRepositoryProvider).findById(id),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final t = snap.data;
        if (t == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Transaksi tidak ditemukan')),
          );
        }
        return _DetailBody(transaction: t);
      },
    );
  }
}

class _DetailBody extends ConsumerWidget {
  final Transaction transaction;
  const _DetailBody({required this.transaction});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDeleted = transaction.deletedAt != null;
    final isExpense = transaction.transactionType == TransactionType.expense;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        actions: [
          if (!isDeleted && isExpense)
            IconButton(
              tooltip: 'Refund',
              icon: const Icon(Icons.replay),
              onPressed: () => context.push(
                '${Routes.transactions}/new?refundFrom=${transaction.id}',
              ),
            ),
          if (!isDeleted)
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, ref),
            )
          else
            IconButton(
              tooltip: 'Pulihkan',
              icon: const Icon(Icons.restore),
              onPressed: () async {
                await ref
                    .read(transactionRepositoryProvider)
                    .restore(transaction.id);
                ref.invalidate(transactionsProvider);
                if (context.mounted) context.pop();
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (isDeleted)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Transaksi ini sudah dihapus (soft delete).',
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
            ),
          _AmountCard(transaction: transaction),
          const SizedBox(height: 16),
          _InfoCard(transaction: transaction),
          if (transaction.linkedTransactionId != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.link),
                title: const Text('Tertaut ke transaksi asal'),
                subtitle: Text(transaction.linkedTransactionId!),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(
                  '${Routes.transactions}/${transaction.linkedTransactionId}',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text(
          'Transaksi akan disembunyikan. Anda bisa memulihkannya nanti.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref
          .read(transactionRepositoryProvider)
          .softDelete(transaction.id);
      ref.invalidate(transactionsProvider);
      if (context.mounted) context.pop();
    }
  }
}

class _AmountCard extends StatelessWidget {
  final Transaction transaction;
  const _AmountCard({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = transaction.transactionType == TransactionType.income;
    final isExpense = transaction.transactionType == TransactionType.expense;
    final color = isIncome
        ? theme.colorScheme.primary
        : (isExpense ? theme.colorScheme.error : null);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              TransactionType.label(transaction.transactionType),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              CurrencyFormatter.format(transaction.amount),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              DateFormat('EEEE, d MMMM yyyy')
                  .format(transaction.transactionDate),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Transaction transaction;
  const _InfoCard({required this.transaction});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          if (transaction.description?.isNotEmpty == true)
            ListTile(
              leading: const Icon(Icons.notes),
              title: const Text('Catatan'),
              subtitle: Text(transaction.description!),
            ),
          ListTile(
            leading: const Icon(Icons.tag),
            title: const Text('ID'),
            subtitle: Text(
              transaction.id,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('Dibuat'),
            subtitle: Text(
              DateFormat('d MMM yyyy HH:mm').format(transaction.createdAt),
            ),
          ),
        ],
      ),
    );
  }
}