import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../../profile/presentation/auth_provider.dart';
import '../data/transaction_repository.dart';
import '../domain/transaction_type.dart';
import 'widgets/account_picker.dart';
import 'widgets/category_picker.dart';
import 'widgets/type_selector.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  /// Jika diisi, form ini adalah refund untuk expense [refundFrom].
  final String? refundFrom;

  const TransactionFormScreen({super.key, this.refundFrom});

  @override
  ConsumerState<TransactionFormScreen> createState() => _State();
}

class _State extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController(text: 'Rp 0');
  final _descCtrl = TextEditingController();

  String _type = TransactionType.expense;
  bool _isAdjustmentPositive = true;
  String? _accountId;
  String? _destinationId;
  String? _categoryId;
  DateTime _date = DateTime.now();
  bool _loading = false;
  String? _error;

  bool get _isRefund => widget.refundFrom != null;
  bool get _isAdjustment => _type == TransactionType.adjustment;
  bool get _needsDestination => TransactionType.needsDestination(_type);
  bool get _needsCategory => TransactionType.needsCategory(_type);

  @override
  void initState() {
    super.initState();
    if (_isRefund) {
      _type = TransactionType.refund;
      _loadRefundSource();
    }
  }

  Future<void> _loadRefundSource() async {
    final original = await ref
        .read(transactionRepositoryProvider)
        .findById(widget.refundFrom!);
    if (original == null || !mounted) return;
    setState(() {
      _accountId = original.accountId;
      _categoryId = original.categoryId;
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_accountId == null) {
      setState(() => _error = 'Pilih akun');
      return;
    }
    if (_needsDestination && _destinationId == null) {
      setState(() => _error = 'Pilih akun tujuan');
      return;
    }
    if (_needsCategory && _categoryId == null) {
      setState(() => _error = 'Pilih kategori');
      return;
    }

    final amount = CurrencyFormatter.parse(_amountCtrl.text) ?? 0;
    if (amount <= 0) {
      setState(() => _error = 'Nominal harus lebih dari Rp 0');
      return;
    }

    final signedAmount =
        (_isAdjustment && !_isAdjustmentPositive) ? -amount : amount;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final ws = ref.read(sessionProvider).activeWorkspace;
      if (ws == null) throw TransactionException('Tidak ada workspace');

      await ref.read(transactionRepositoryProvider).create(
            workspaceId: ws.id,
            accountId: _accountId!,
            destinationAccountId: _needsDestination ? _destinationId : null,
            categoryId: (_needsCategory || _isRefund) ? _categoryId : null,
            type: _type,
            amount: signedAmount,
            date: _date,
            description: _descCtrl.text,
            linkedTransactionId: widget.refundFrom,
          );

      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isRefund ? 'Refund Transaksi' : 'Transaksi Baru'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (!_isRefund) ...[
                TypeSelector(
                  selected: _type,
                  onChanged: (t) => setState(() {
                    _type = t;
                    if (!_needsDestination) _destinationId = null;
                    if (!_needsCategory) _categoryId = null;
                    _error = null;
                  }),
                ),
                const SizedBox(height: 20),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.replay,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Refund tertaut ke pengeluaran asal '
                          '(akun & kategori terisi otomatis).',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
              if (_isAdjustment) ...[
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.add),
                      label: Text('Tambah Saldo (+)'),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.remove),
                      label: Text('Kurang Saldo (-)'),
                    ),
                  ],
                  selected: {_isAdjustmentPositive},
                  onSelectionChanged: (s) =>
                      setState(() => _isAdjustmentPositive = s.first),
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _amountCtrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [RupiahInputFormatter()],
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                decoration: const InputDecoration(
                  labelText: 'Nominal',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (v) {
                  final n = CurrencyFormatter.parse(v ?? '');
                  if (n == null || n <= 0) return 'Nominal wajib diisi';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AccountPicker(
                label: _needsDestination ? 'Dari Akun' : 'Akun',
                selectedId: _accountId,
                onChanged: (id) => setState(() {
                  _accountId = id;
                  if (_destinationId == id) _destinationId = null;
                }),
              ),
              const SizedBox(height: 12),
              if (_needsDestination) ...[
                AccountPicker(
                  label: 'Ke Akun',
                  selectedId: _destinationId,
                  excludeId: _accountId,
                  onChanged: (id) => setState(() => _destinationId = id),
                ),
                const SizedBox(height: 12),
              ],
              if (_needsCategory || _isRefund) ...[
                CategoryPicker(
                  label: 'Kategori',
                  type: _isRefund ? TransactionType.expense : _type,
                  selectedId: _categoryId,
                  onChanged: (id) => setState(() => _categoryId = id),
                ),
                const SizedBox(height: 12),
              ],
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _date = d);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text('${_date.day}/${_date.month}/${_date.year}'),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLength: 100,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Contoh: Selisih saldo rekening',
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isRefund ? 'Simpan Refund' : 'Simpan Transaksi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}