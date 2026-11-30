import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/qris_transaction.dart';
import '../utils/currency_formatter.dart';

/// Reusable widget untuk menampilkan satu kartu transaksi QRIS masuk.
///
/// Menampilkan nominal QRIS, daftar barang terjual, status selisih harga (Delta),
/// serta tombol aksi catat barang, TTS, dan hapus.
class TransactionCard extends StatelessWidget {
  final QrisTransaction transaction;
  final VoidCallback onRecordPressed;
  final VoidCallback? onVoicePressed;
  final VoidCallback? onSpeakPressed;
  final VoidCallback? onDeletePressed;

  const TransactionCard({
    super.key,
    required this.transaction,
    required this.onRecordPressed,
    this.onVoicePressed,
    this.onSpeakPressed,
    this.onDeletePressed,
  });

  @override
  Widget build(BuildContext context) {
    final timeText = DateFormat('dd MMM, HH:mm').format(transaction.timestamp);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: transaction.hasDiscrepancy
            ? BorderSide(color: Colors.red.shade300, width: 1.2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colorScheme.primaryContainer,
                  child: Icon(
                    Icons.qr_code_2,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        CurrencyFormatter.formatRupiah(transaction.grossAmount),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${transaction.issuer} • $timeText • ${transaction.id}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onSpeakPressed != null)
                  IconButton(
                    icon: const Icon(Icons.volume_up_outlined),
                    tooltip: 'Bacakan nominal',
                    onPressed: onSpeakPressed,
                  ),
                if (onDeletePressed != null)
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline,
                      color: Colors.red.shade400,
                    ),
                    tooltip: 'Hapus transaksi',
                    onPressed: onDeletePressed,
                  ),
              ],
            ),
            const Divider(height: 20),
            if (!transaction.isRecorded)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: Colors.orange.shade800,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Rincian barang belum dicatat',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (onVoicePressed != null) ...[
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: onVoicePressed,
                            icon: const Icon(Icons.mic_none, size: 18),
                            label: const Text('Dikte Barang'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onRecordPressed,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Input Manual'),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            else ...[
              ...transaction.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${item.name} (${item.qty}x @ ${CurrencyFormatter.formatRupiah(item.unitPrice)})',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatRupiah(item.subtotal),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _buildDiscrepancyBanner(),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onVoicePressed != null)
                    TextButton.icon(
                      onPressed: onVoicePressed,
                      icon: const Icon(Icons.mic_none, size: 18),
                      label: const Text('Dikte Barang'),
                    ),
                  TextButton.icon(
                    onPressed: onRecordPressed,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Ubah Barang'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Menampilkan banner status kecocokan harga (hijau jika pas, merah jika ada selisih Delta != 0).
  Widget _buildDiscrepancyBanner() {
    if (!transaction.hasDiscrepancy) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle, size: 16, color: Colors.green.shade700),
            const SizedBox(width: 6),
            Text(
              'Nominal sesuai (Total barang ${CurrencyFormatter.formatRupiah(transaction.itemsTotal)})',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.green.shade800,
              ),
            ),
          ],
        ),
      );
    }

    final delta = transaction.discrepancy;
    final label = transaction.isUnderpaid
        ? 'PERINGATAN: Pembeli kurang bayar ${CurrencyFormatter.formatRupiah(delta.abs())}'
        : 'Selisih lebih bayar ${CurrencyFormatter.formatRupiah(delta.abs())}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 16,
            color: Colors.red.shade700,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$label (Total barang: ${CurrencyFormatter.formatRupiah(transaction.itemsTotal)})',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.red.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
