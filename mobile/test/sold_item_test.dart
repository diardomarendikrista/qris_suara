import 'package:flutter_test/flutter_test.dart';
import 'package:qris_suara/models/sold_item.dart';

void main() {
  // Pengujian unit untuk model SoldItem (perhitungan subtotal, serialisasi, dan copyWith).
  group('SoldItem', () {
    test('menghitung subtotal dari qty dikali unitPrice', () {
      // Arrange: siapkan item dengan jumlah 3 dan harga satuan Rp 15.000
      const item = SoldItem(
        transactionId: 'QRIS-101',
        name: 'Sosis Bakar',
        qty: 3,
        unitPrice: 15000,
      );

      // Act: ambil nilai subtotal item
      final subtotal = item.subtotal;

      // Assert: pastikan subtotal bernilai 45.000
      expect(subtotal, equals(45000));
    });

    test('toMap dan fromMap mengonversi data item beserta nilai default', () {
      // Arrange: siapkan Map seperti hasil query dari SQLite tanpa category dan note
      final rawMap = {
        'id': 10,
        'transaction_id': 'QRIS-102',
        'name': 'Kentang Goreng',
        'qty': 2,
        'unit_price': 18000,
        'category': null,
        'note': null,
      };

      // Act: ubah Map ke SoldItem lalu konversi kembali ke Map
      final item = SoldItem.fromMap(rawMap);
      final backToMap = item.toMap();

      // Assert: pastikan field terisi benar dan nilai null menjadi string kosong
      expect(item.id, equals(10));
      expect(item.transactionId, equals('QRIS-102'));
      expect(item.name, equals('Kentang Goreng'));
      expect(item.qty, equals(2));
      expect(item.unitPrice, equals(18000));
      expect(item.category, equals(''));
      expect(item.note, equals(''));
      expect(backToMap['subtotal'], isNull);
      expect(backToMap['unit_price'], equals(18000));
    });

    test('copyWith hanya memperbarui field yang diberikan', () {
      // Arrange: siapkan item awal
      const item = SoldItem(
        id: 1,
        transactionId: 'QRIS-103',
        name: 'Nugget',
        qty: 1,
        unitPrice: 22000,
        category: 'Frozen Food',
      );

      // Act: perbarui jumlah barang menjadi 4
      final updated = item.copyWith(qty: 4);

      // Assert: qty dan subtotal berubah, sedangkan field lain tetap sama
      expect(updated.qty, equals(4));
      expect(updated.subtotal, equals(88000));
      expect(updated.name, equals('Nugget'));
      expect(updated.category, equals('Frozen Food'));
    });
  });
}
