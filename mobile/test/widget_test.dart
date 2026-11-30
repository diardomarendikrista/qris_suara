import 'package:flutter_test/flutter_test.dart';
import 'package:qris_suara/models/qris_transaction.dart';
import 'package:qris_suara/models/sold_item.dart';

void main() {
  test('QrisTransaction calculates itemsTotal and underpaid discrepancy', () {
    final tx = QrisTransaction(
      id: 'QRIS-TEST',
      grossAmount: 50000,
      issuer: 'GoPay',
      timestamp: DateTime(2026, 11, 30, 10, 0),
      items: const [
        SoldItem(
          transactionId: 'QRIS-TEST',
          name: 'Kentang Frozen',
          qty: 1,
          unitPrice: 30000,
        ),
        SoldItem(
          transactionId: 'QRIS-TEST',
          name: 'Sosis',
          qty: 1,
          unitPrice: 25000,
        ),
      ],
    );

    expect(tx.isRecorded, isTrue);
    expect(tx.itemsTotal, 55000);
    expect(tx.discrepancy, -5000);
    expect(tx.hasDiscrepancy, isTrue);
    expect(tx.isUnderpaid, isTrue);
  });
}
