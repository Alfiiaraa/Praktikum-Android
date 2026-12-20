import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../profile/presentation/auth_provider.dart';
import '../data/workspace_repository.dart';

final profileWorkspacesProvider = FutureProvider<List<Workspace>>((ref) async {
  final profile = ref.watch(sessionProvider).activeProfile;
  if (profile == null) return const [];
  return ref.read(workspaceRepositoryProvider).forProfile(profile.id);
});

class WorkspaceSwitcher extends ConsumerWidget {
  const WorkspaceSwitcher({super.key});

  static const _kAddWorkspace = '__add_workspace__';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(sessionProvider).activeWorkspace;
    final workspacesAsync = ref.watch(profileWorkspacesProvider);
    final workspaces = workspacesAsync.value ?? const <Workspace>[];

    if (active == null) return const SizedBox.shrink();

    return PopupMenuButton<String>(
      tooltip: 'Ganti Workspace',
      onSelected: (value) async {
        if (value == _kAddWorkspace) {
          await showDialog<void>(
            context: context,
            builder: (_) => const _CreateWorkspaceDialog(),
          );
          return;
        }
        final selected = workspaces.where((w) => w.id == value).firstOrNull;
        if (selected != null) {
          await ref.read(authStateProvider.notifier).switchWorkspace(selected);
        }
      },
      itemBuilder: (_) => [
        ...workspaces.map(
          (ws) => PopupMenuItem<String>(
            value: ws.id,
            child: Row(
              children: [
                Icon(
                  ws.type == 'family' ? Icons.family_restroom : Icons.person,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(ws.name)),
                if (ws.id == active.id) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check, size: 18),
                ],
              ],
            ),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: _kAddWorkspace,
          child: Row(
            children: [
              Icon(Icons.add),
              SizedBox(width: 8),
              Text('Tambah Workspace'),
            ],
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              active.type == 'family' ? Icons.family_restroom : Icons.person,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              active.name,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}

class _CreateWorkspaceDialog extends ConsumerStatefulWidget {
  const _CreateWorkspaceDialog();

  @override
  ConsumerState<_CreateWorkspaceDialog> createState() =>
      _CreateWorkspaceDialogState();
}

class _CreateWorkspaceDialogState
    extends ConsumerState<_CreateWorkspaceDialog> {
  final _nameCtrl = TextEditingController();
  String _type = 'personal';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Nama minimal 2 karakter');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(authStateProvider.notifier)
          .createWorkspaceAndSelect(name: name, type: _type);
      ref.invalidate(profileWorkspacesProvider);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Workspace'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              maxLength: 32,
              decoration: const InputDecoration(
                labelText: 'Nama workspace',
                hintText: 'Contoh: Keuangan Keluarga',
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'personal',
                  label: Text('Pribadi'),
                  icon: Icon(Icons.person_outline),
                ),
                ButtonSegment(
                  value: 'family',
                  label: Text('Keluarga'),
                  icon: Icon(Icons.family_restroom),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}