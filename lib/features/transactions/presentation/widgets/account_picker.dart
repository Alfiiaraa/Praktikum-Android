import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../../accounts/presentation/account_provider.dart';

class AccountPicker extends ConsumerWidget {
  const AccountPicker({
    super.key,
    required this.label,
    required this.selectedId,
    required this.onChanged,
    this.excludeId,
  });

  final String label;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final String? excludeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsWithBalanceProvider);

    return accountsAsync.when(
      loading: () => InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        child: const Text('Memuat akun...'),
      ),
      error: (err, _) => Text('Gagal memuat akun: $err'),
      data: (items) {
        final filtered = excludeId == null
            ? items
            : items.where((e) => e.account.id != excludeId).toList();

        final effectiveValue = filtered.any((e) => e.account.id == selectedId)
            ? selectedId
            : null;

        return DropdownButtonFormField<String>(
          value: effectiveValue,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          items: filtered.map((item) {
            return DropdownMenuItem<String>(
              value: item.account.id,
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet_outlined, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.account.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    CurrencyFormatter.format(item.balance),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Pilih $label terlebih dahulu';
            }
            return null;
          },
        );
      },
    );
  }
}