import 'package:flutter_test/flutter_test.dart';
import 'package:qris_suara/models/qris_transaction.dart';
import 'package:qris_suara/models/sold_item.dart';

void main() {
  // Pengujian unit untuk logika kalkulasi dan serialisasi pada entity QrisTransaction.
  group('QrisTransaction - Kalkulasi & Status Selisih', () {
    test('menghitung itemsTotal dan selisih kurang bayar dengan benar', () {
      // Arrange: siapkan transaksi Rp 50.000 dengan total barang Rp 55.000
      final tx = QrisTransaction(
        id: 'QRIS-001',
        grossAmount: 50000,
        issuer: 'GoPay',
        timestamp: DateTime(2026, 11, 30, 10, 0),
        items: const [
          SoldItem(
            transactionId: 'QRIS-001',
            name: 'Kentang Frozen',
            qty: 1,
            unitPrice: 30000,
          ),
          SoldItem(
            transactionId: 'QRIS-001',
            name: 'Sosis',
            qty: 1,
            unitPrice: 25000,
          ),
        ],
      );

      // Act: ambil hasil kalkulasi properti bisnis
      final isRecorded = tx.isRecorded;
      final itemsTotal = tx.itemsTotal;
      final discrepancy = tx.discrepancy;
      final hasDiscrepancy = tx.hasDiscrepancy;
      final isUnderpaid = tx.isUnderpaid;

      // Assert: pastikan total barang Rp 55.000 dan terdeteksi kurang bayar Rp 5.000
      expect(isRecorded, isTrue);
      expect(itemsTotal, equals(55000));
      expect(discrepancy, equals(-5000));
      expect(hasDiscrepancy, isTrue);
      expect(isUnderpaid, isTrue);
    });

    test('menghitung status pas bayar tanpa selisih dengan benar', () {
      // Arrange: siapkan transaksi Rp 40.000 dengan total barang tepat Rp 40.000
      final tx = QrisTransaction(
        id: 'QRIS-002',
        grossAmount: 40000,
        issuer: 'Dana',
        timestamp: DateTime(2026, 11, 30, 11, 15),
        items: const [
          SoldItem(
            transactionId: 'QRIS-002',
            name: 'Nugget Ayam',
            qty: 2,
            unitPrice: 20000,
          ),
        ],
      );

      // Act: evaluasi status pencatatan dan selisih
      final itemsTotal = tx.itemsTotal;
      final discrepancy = tx.discrepancy;
      final hasDiscrepancy = tx.hasDiscrepancy;
      final isUnderpaid = tx.isUnderpaid;

      // Assert: pastikan selisih bernilai 0 dan tidak dianggap kurang bayar
      expect(itemsTotal, equals(40000));
      expect(discrepancy, equals(0));
      expect(hasDiscrepancy, isFalse);
      expect(isUnderpaid, isFalse);
    });

    test('menghitung status lebih bayar dengan benar', () {
      // Arrange: siapkan transaksi Rp 50.000 dengan total barang Rp 45.000
      final tx = QrisTransaction(
        id: 'QRIS-003',
        grossAmount: 50000,
        issuer: 'OVO',
        timestamp: DateTime(2026, 11, 30, 12, 30),
        items: const [
          SoldItem(
            transactionId: 'QRIS-003',
            name: 'Bakso Sapi',
            qty: 3,
            unitPrice: 15000,
          ),
        ],
      );

      // Act: evaluasi selisih nominal
      final discrepancy = tx.discrepancy;
      final hasDiscrepancy = tx.hasDiscrepancy;
      final isUnderpaid = tx.isUnderpaid;

      // Assert: selisih positif (+5000), ada selisih, namun bukan kurang bayar
      expect(discrepancy, equals(5000));
      expect(hasDiscrepancy, isTrue);
      expect(isUnderpaid, isFalse);
    });

    test('transaksi tanpa barang memiliki isRecorded dan hasDiscrepancy false', () {
      // Arrange: siapkan transaksi baru yang belum memiliki daftar barang
      final tx = QrisTransaction(
        id: 'QRIS-004',
        grossAmount: 25000,
        issuer: 'BCA QRIS',
        timestamp: DateTime(2026, 11, 30, 13, 0),
      );

      // Act: cek status transaksi yang belum dicatat
      final isRecorded = tx.isRecorded;
      final itemsTotal = tx.itemsTotal;
      final hasDiscrepancy = tx.hasDiscrepancy;

      // Assert: transaksi belum dicatat dan belum memicu peringatan selisih
      expect(isRecorded, isFalse);
      expect(itemsTotal, equals(0));
      expect(hasDiscrepancy, isFalse);
    });
  });

  group('QrisTransaction - Serialisasi Map SQLite', () {
    test('toMap dan fromMap mempertahankan data transaksi dengan akurat', () {
      // Arrange: siapkan entity QrisTransaction dan daftar itemnya
      final timestamp = DateTime(2026, 11, 30, 14, 45);
      final original = QrisTransaction(
        id: 'QRIS-005',
        grossAmount: 75000,
        issuer: 'ShopeePay',
        timestamp: timestamp,
      );
      const items = [
        SoldItem(
          id: 1,
          transactionId: 'QRIS-005',
          name: 'Dimsum Ayam',
          qty: 3,
          unitPrice: 25000,
        ),
      ];

      // Act: ubah ke Map lalu bentuk kembali menjadi QrisTransaction
      final map = original.toMap();
      final restored = QrisTransaction.fromMap(map, items: items);

      // Assert: pastikan seluruh field utama dan items sesuai dengan data awal
      expect(restored.id, equals('QRIS-005'));
      expect(restored.grossAmount, equals(75000));
      expect(restored.issuer, equals('ShopeePay'));
      expect(restored.timestamp, equals(timestamp));
      expect(restored.items.length, equals(1));
      expect(restored.itemsTotal, equals(75000));
    });
  });
}
