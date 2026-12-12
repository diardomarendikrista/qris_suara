import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../utils/currency_formatter.dart';
import '../viewmodels/cashier_viewmodel.dart';
import '../viewmodels/history_viewmodel.dart';
import '../widgets/transaction_card.dart';
import '../widgets/voice_dictation_sheet.dart';
import 'item_form_page.dart';

/// Halaman Riwayat Transaksi dengan Filter Tanggal (US-04) menggunakan [Consumer<HistoryViewModel>].
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  /// Membuka pemilih tanggal lalu memuat ulang riwayat sesuai tanggal yang dipilih.
  Future<void> _pickDate(BuildContext context, HistoryViewModel vm) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: vm.selectedDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      await vm.loadHistory(date: picked);
    }
  }

  /// Meminta konfirmasi sebelum menghapus transaksi di [HistoryViewModel] dan menyinkronkan [CashierViewModel].
  Future<void> _confirmDelete(
    BuildContext context,
    HistoryViewModel historyVm,
    String id,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text('Transaksi $id beserta catatan barangnya akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await historyVm.deleteTransaction(id);
      if (context.mounted) {
        await context.read<CashierViewModel>().refreshTransactions();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HistoryViewModel>(
      builder: (context, vm, _) {
        final dateLabel = vm.selectedDate == null
            ? 'Semua Tanggal'
            : DateFormat('dd MMM yyyy').format(vm.selectedDate!);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Riwayat Penjualan'),
            actions: [
              IconButton(
                icon: const Icon(Icons.calendar_month_outlined),
                tooltip: 'Filter tanggal',
                onPressed: () => _pickDate(context, vm),
              ),
              if (vm.selectedDate != null)
                IconButton(
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  tooltip: 'Tampilkan semua tanggal',
                  onPressed: vm.clearFilter,
                ),
            ],
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$dateLabel (${vm.transactions.length} transaksi)',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      CurrencyFormatter.formatRupiah(vm.totalFilteredOmzet),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: vm.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : vm.transactions.isEmpty
                    ? const Center(
                        child: Text('Tidak ada transaksi pada periode ini.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: vm.transactions.length,
                        itemBuilder: (context, index) {
                          final tx = vm.transactions[index];
                          return TransactionCard(
                            transaction: tx,
                            onRecordPressed: () async {
                              final saved = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ItemFormPage(transaction: tx),
                                ),
                              );
                              if (saved == true && context.mounted) {
                                await vm.loadHistory(date: vm.selectedDate);
                              }
                            },
                            onVoicePressed: () => showVoiceDictationSheet(
                              context,
                              transaction: tx,
                              onItemsParsed: (items) async {
                                await context
                                    .read<CashierViewModel>()
                                    .saveTransactionItems(tx.id, items);
                                if (context.mounted) {
                                  await vm.loadHistory(date: vm.selectedDate);
                                }
                              },
                              onManualFallback: () async {
                                final saved = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ItemFormPage(transaction: tx),
                                  ),
                                );
                                if (saved == true && context.mounted) {
                                  await vm.loadHistory(date: vm.selectedDate);
                                }
                              },
                            ),
                            onDeletePressed: () =>
                                _confirmDelete(context, vm, tx.id),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
