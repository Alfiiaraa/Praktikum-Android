import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../categories/domain/category_colors.dart';
import '../../../categories/domain/category_icons.dart';
import '../../../categories/presentation/category_provider.dart';

class CategoryPicker extends ConsumerWidget {
  final String label;
  final String type; // income | expense
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  const CategoryPicker({
    super.key,
    required this.label,
    required this.type,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(categoriesProvider(type));

    return async.when(
      loading: () => const SizedBox(
        height: 52,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Text('Error: $e'),
      data: (list) {
        if (list.isEmpty) {
          return InputDecorator(
            decoration: InputDecoration(labelText: label),
            child: const Text('Belum ada kategori'),
          );
        }

        final selected = list.where((c) => c.id == selectedId).firstOrNull;

        return DropdownButtonFormField<String>(
          value: selected?.id,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: selected != null
                ? Icon(
                    CategoryIcons.fromName(selected.icon),
                    color: CategoryColors.fromValue(selected.color),
                  )
                : const Icon(Icons.category_outlined),
          ),
          items: list.map((c) {
            final color = CategoryColors.fromValue(c.color);
            return DropdownMenuItem(
              value: c.id,
              child: Row(
                children: [
                  Icon(CategoryIcons.fromName(c.icon), size: 18, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        );
      },
    );
  }
}