import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/qris_transaction.dart';
import '../models/sold_item.dart';
import '../utils/currency_formatter.dart';
import '../viewmodels/cashier_viewmodel.dart';

/// Halaman Form pencatatan barang terjual untuk satu transaksi QRIS (US-02 & US-03).
///
/// Memungkinkan penambahan satu atau beberapa barang beserta harga satuan,
/// lalu mengecek selisih nominal (Delta) sebelum menyimpan ke [CashierViewModel].
class ItemFormPage extends StatefulWidget {
  final QrisTransaction transaction;

  const ItemFormPage({super.key, required this.transaction});

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _qtyController;
  late final TextEditingController _priceController;
  late final TextEditingController _categoryController;
  late final TextEditingController _noteController;

  late List<SoldItem> _draftItems;

  @override
  void initState() {
    super.initState();
    _draftItems = List<SoldItem>.from(widget.transaction.items);
    _nameController = TextEditingController();
    _qtyController = TextEditingController(text: '1');
    _priceController = TextEditingController(
      text: _draftItems.isEmpty
          ? widget.transaction.grossAmount.toString()
          : '',
    );
    _categoryController = TextEditingController();
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    _categoryController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int get _draftTotal =>
      _draftItems.fold(0, (sum, item) => sum + item.subtotal);

  int get _draftDiscrepancy => widget.transaction.grossAmount - _draftTotal;

  /// Memvalidasi input form lalu menambahkan barang sementara ke daftar [_draftItems].
  void _addDraftItem() {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final qty = int.parse(_qtyController.text.trim());
    final unitPrice = int.parse(_priceController.text.trim());
    final category = _categoryController.text.trim();
    final note = _noteController.text.trim();

    setState(() {
      _draftItems.add(
        SoldItem(
          transactionId: widget.transaction.id,
          name: name,
          qty: qty,
          unitPrice: unitPrice,
          category: category,
          note: note,
        ),
      );
      _nameController.clear();
      _qtyController.text = '1';
      _priceController.clear();
      _noteController.clear();
    });
  }

  /// Menampilkan dialog konfirmasi beserta selisih (Delta), lalu menyimpan ke [CashierViewModel].
  Future<void> _confirmAndSave() async {
    if (_draftItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan minimal 1 barang terlebih dahulu.'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Simpan Barang'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Transaksi: ${widget.transaction.id} (${widget.transaction.issuer})',
              ),
              Text(
                'QRIS Masuk: ${CurrencyFormatter.formatRupiah(widget.transaction.grossAmount)}',
              ),
              Text(
                'Total Barang: ${CurrencyFormatter.formatRupiah(_draftTotal)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _draftDiscrepancy < 0 ? Colors.red.shade700 : null,
                ),
              ),
              if (_draftDiscrepancy != 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _draftDiscrepancy < 0
                        ? 'Peringatan: Pembeli kurang bayar ${CurrencyFormatter.formatRupiah(_draftDiscrepancy.abs())}!'
                        : 'Selisih lebih bayar: ${CurrencyFormatter.formatRupiah(_draftDiscrepancy.abs())}',
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      await context.read<CashierViewModel>().saveTransactionItems(
        widget.transaction.id,
        _draftItems,
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Catat Barang • ${widget.transaction.id}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSummaryHeader(),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Barang',
                      hintText: 'Contoh: Kentang Frozen 1kg',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama barang wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _qtyController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Qty',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final parsed = int.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed <= 0) {
                              return 'Qty harus > 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Harga Satuan (Rp)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final parsed = int.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed <= 0) {
                              return 'Harga harus > 0';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _categoryController,
                          decoration: const InputDecoration(
                            labelText: 'Kategori (Opsional)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            labelText: 'Catatan (Opsional)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _addDraftItem,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah ke Daftar Barang'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Daftar Barang (${_draftItems.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_draftItems.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Belum ada barang ditambahkan.',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              ..._draftItems.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                return Card(
                  child: ListTile(
                    title: Text(item.name),
                    subtitle: Text(
                      item.category.isEmpty
                          ? '${item.qty}x @ ${CurrencyFormatter.formatRupiah(item.unitPrice)}'
                          : '${item.qty}x @ ${CurrencyFormatter.formatRupiah(item.unitPrice)} • ${item.category}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          CurrencyFormatter.formatRupiah(item.subtotal),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            setState(() => _draftItems.removeAt(idx));
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _confirmAndSave,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Simpan Rincian Transaksi'),
            ),
          ],
        ),
      ),
    );
  }

  /// Menampilkan ringkasan nominal QRIS masuk vs total barang sementara (live preview Delta).
  Widget _buildSummaryHeader() {
    final isUnderpaid = _draftItems.isNotEmpty && _draftDiscrepancy < 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isUnderpaid
            ? Colors.red.shade50
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'QRIS Masuk (${widget.transaction.issuer}): ${CurrencyFormatter.formatRupiah(widget.transaction.grossAmount)}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Total Barang Tercatat: ${CurrencyFormatter.formatRupiah(_draftTotal)}',
          ),
          if (_draftItems.isNotEmpty)
            Text(
              _draftDiscrepancy == 0
                  ? 'Status: Nominal Sesuai'
                  : 'Selisih: ${CurrencyFormatter.formatRupiah(_draftDiscrepancy)}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: _draftDiscrepancy == 0
                    ? Colors.green.shade700
                    : Colors.red.shade700,
              ),
            ),
        ],
      ),
    );
  }
}
