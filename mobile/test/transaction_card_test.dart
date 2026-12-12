import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qris_suara/models/qris_transaction.dart';
import 'package:qris_suara/models/sold_item.dart';
import 'package:qris_suara/widgets/transaction_card.dart';

void main() {
  // Pengujian widget untuk komponen TransactionCard pada berbagai kondisi transaksi.
  group('TransactionCard Widget Test', () {
    testWidgets(
      'menampilkan status belum dicatat dan memicu tombol Input Manual',
      (WidgetTester tester) async {
        // Arrange: siapkan transaksi tanpa item dan variabel pelacak klik tombol
        var recordPressed = false;
        final tx = QrisTransaction(
          id: 'QRIS-W01',
          grossAmount: 35000,
          issuer: 'GoPay',
          timestamp: DateTime(2026, 11, 30, 9, 30),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TransactionCard(
                transaction: tx,
                onRecordPressed: () => recordPressed = true,
              ),
            ),
          ),
        );

        // Act: tekan tombol Input Manual pada kartu transaksi
        await tester.tap(find.text('Input Manual'));
        await tester.pump();

        // Assert: pastikan nominal, issuer, peringatan belum dicatat tampil, dan callback terpanggil
        expect(find.text('Rp 35.000'), findsOneWidget);
        expect(find.textContaining('GoPay'), findsOneWidget);
        expect(find.text('Rincian barang belum dicatat'), findsOneWidget);
        expect(recordPressed, isTrue);
      },
    );

    testWidgets(
      'menampilkan peringatan kurang bayar saat nominal barang melebihi QRIS',
      (WidgetTester tester) async {
        // Arrange: siapkan transaksi Rp 50.000 dengan total barang Rp 55.000
        final tx = QrisTransaction(
          id: 'QRIS-W02',
          grossAmount: 50000,
          issuer: 'Dana',
          timestamp: DateTime(2026, 11, 30, 10, 15),
          items: const [
            SoldItem(
              transactionId: 'QRIS-W02',
              name: 'Kentang Frozen',
              qty: 1,
              unitPrice: 30000,
            ),
            SoldItem(
              transactionId: 'QRIS-W02',
              name: 'Sosis',
              qty: 1,
              unitPrice: 25000,
            ),
          ],
        );

        // Act: render widget TransactionCard ke layar uji
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TransactionCard(transaction: tx, onRecordPressed: () {}),
            ),
          ),
        );

        // Assert: pastikan rincian barang dan banner peringatan kurang bayar muncul
        expect(find.textContaining('Kentang Frozen'), findsOneWidget);
        expect(
          find.textContaining('PERINGATAN: Pembeli kurang bayar Rp 5.000'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'menampilkan status nominal sesuai dan memicu tombol suara TTS',
      (WidgetTester tester) async {
        // Arrange: siapkan transaksi pas bayar dan pelacak tombol suara
        var speakPressed = false;
        final tx = QrisTransaction(
          id: 'QRIS-W03',
          grossAmount: 20000,
          issuer: 'OVO',
          timestamp: DateTime(2026, 11, 30, 11, 0),
          items: const [
            SoldItem(
              transactionId: 'QRIS-W03',
              name: 'Es Teh',
              qty: 4,
              unitPrice: 5000,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TransactionCard(
                transaction: tx,
                onRecordPressed: () {},
                onSpeakPressed: () => speakPressed = true,
              ),
            ),
          ),
        );

        // Act: tekan ikon speaker untuk membacakan nominal
        await tester.tap(find.byIcon(Icons.volume_up_outlined));
        await tester.pump();

        // Assert: pastikan banner hijau nominal sesuai tampil dan callback suara terpanggil
        expect(
          find.text('Nominal sesuai (Total barang Rp 20.000)'),
          findsOneWidget,
        );
        expect(speakPressed, isTrue);
      },
    );
  });
}
