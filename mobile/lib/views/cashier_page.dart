import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/qris_transaction.dart';
import '../utils/currency_formatter.dart';
import '../viewmodels/cashier_viewmodel.dart';
import '../widgets/transaction_card.dart';
import '../widgets/voice_dictation_sheet.dart';
import 'item_form_page.dart';

/// Halaman Kasir Utama (US-01, US-02, US-03) menggunakan [Consumer<CashierViewModel>].
///
/// Mempertahankan identitas visual SuaraQRIS (Hero Card Omzet hijau teal,
/// card toggle Mode Kasir, dan daftar [TransactionCard]) dengan arsitektur MVVM.
class CashierPage extends StatelessWidget {
  const CashierPage({super.key});

  /// Membuka halaman Form pencatatan barang untuk transaksi tertentu.
  Future<void> _openItemForm(
    BuildContext context,
    QrisTransaction transaction,
  ) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ItemFormPage(transaction: transaction)),
    );
  }

  /// Memicu simulasi QRIS masuk melalui [CashierViewModel] dan menampilkan SnackBar status.
  Future<void> _simulateIncoming(
    BuildContext context,
    CashierViewModel vm,
  ) async {
    final newTx = await vm.simulateIncomingQris();
    if (!context.mounted) return;
    if (newTx == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(vm.errorMessage ?? 'Gagal menjalankan simulasi QRIS.'),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'QRIS Masuk: ${CurrencyFormatter.formatRupiah(newTx.grossAmount)} (${newTx.issuer})',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CashierViewModel>(
      builder: (context, vm, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('SuaraQRIS'),
            actions: [
              TextButton.icon(
                onPressed: () => _simulateIncoming(context, vm),
                icon: const Icon(Icons.qr_code_2),
                label: const Text('Simulasi QRIS'),
              ),
            ],
          ),
          body: vm.isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: vm.refreshTransactions,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      _buildHeroSummaryCard(vm),
                      _buildCashierModeCard(vm),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          'Transaksi QRIS Masuk',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (vm.transactions.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: Text(
                              'Belum ada transaksi QRIS.\nTekan "Simulasi QRIS" untuk mencoba.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        ...vm.transactions.map(
                          (tx) => TransactionCard(
                            transaction: tx,
                            onRecordPressed: () => _openItemForm(context, tx),
                            onVoicePressed: () => showVoiceDictationSheet(
                              context,
                              transaction: tx,
                              onItemsParsed: (items) =>
                                  vm.saveTransactionItems(tx.id, items),
                              onManualFallback: () =>
                                  _openItemForm(context, tx),
                            ),
                            onSpeakPressed: () => vm.speakTransaction(tx),
                          ),
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  /// Membangun card ringkasan omzet hari ini beserta pill status transaksi & selisih.
  Widget _buildHeroSummaryCard(CashierViewModel vm) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.teal.shade800,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL OMZET QRIS HARI INI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: Colors.teal.shade100,
                ),
              ),
              Icon(
                Icons.payments_outlined,
                size: 18,
                color: Colors.teal.shade100,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            CurrencyFormatter.formatRupiah(vm.totalOmzet),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _HeroPill(
                text: '${vm.transactions.length} transaksi',
                backgroundColor: Colors.teal.shade700,
                textColor: Colors.white,
              ),
              if (vm.unrecordedCount > 0)
                _HeroPill(
                  icon: Icons.inventory_2_outlined,
                  text: '${vm.unrecordedCount} belum dicatat barangnya',
                  backgroundColor: Colors.orange.shade700,
                  textColor: Colors.white,
                ),
              if (vm.discrepancyCount > 0)
                _HeroPill(
                  icon: Icons.warning_amber_rounded,
                  text: '${vm.discrepancyCount} selisih',
                  backgroundColor: Colors.red.shade600,
                  textColor: Colors.white,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Membangun card toggle Mode Jaga Kasir (Wakelock) agar layar tetap menyala.
  Widget _buildCashierModeCard(CashierViewModel vm) {
    final active = vm.isCashierModeActive;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: active ? 2 : 0.8,
      color: active ? Colors.teal.shade50 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: active ? Colors.teal.shade300 : Colors.grey.shade300,
        ),
      ),
      child: ListTile(
        leading: Icon(
          active ? Icons.stay_current_portrait : Icons.mobile_off_outlined,
          color: active ? Colors.teal.shade800 : Colors.grey.shade600,
        ),
        title: Text(
          active ? 'Mode Jaga Kasir Aktif' : 'Mode Jaga Kasir Nonaktif',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: active ? Colors.teal.shade900 : Colors.black87,
          ),
        ),
        subtitle: Text(
          active
              ? 'Layar HP tetap menyala terus (Wakelock ON)'
              : 'Ketuk agar layar HP tetap menyala',
          style: TextStyle(
            fontSize: 12,
            color: active ? Colors.teal.shade700 : Colors.grey.shade600,
          ),
        ),
        trailing: Switch(
          value: active,
          onChanged: (_) => vm.toggleCashierMode(),
        ),
        onTap: () => vm.toggleCashierMode(),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color backgroundColor;
  final Color textColor;

  const _HeroPill({
    this.icon,
    required this.text,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
