import 'package:flutter_test/flutter_test.dart';
import 'package:qris_suara/utils/currency_formatter.dart';

void main() {
  // Pengujian unit untuk utilitas pemformatan mata uang Rupiah.
  group('CurrencyFormatter.formatRupiah', () {
    test('memformat angka nol menjadi Rp 0', () {
      // Arrange: siapkan nominal nol
      const int amount = 0;

      // Act: panggil fungsi formatRupiah
      final result = CurrencyFormatter.formatRupiah(amount);

      // Assert: pastikan hasil sesuai format Rupiah tanpa desimal
      expect(result, equals('Rp 0'));
    });

    test('memformat angka ribuan dengan pemisah titik', () {
      // Arrange: siapkan nominal lima puluh lima ribu
      const int amount = 55000;

      // Act: panggil fungsi formatRupiah
      final result = CurrencyFormatter.formatRupiah(amount);

      // Assert: pastikan pemisah ribuan menggunakan titik sesuai lokal Indonesia
      expect(result, equals('Rp 55.000'));
    });

    test('memformat angka jutaan dengan pemisah titik yang benar', () {
      // Arrange: siapkan nominal satu juta dua ratus lima puluh ribu
      const int amount = 1250000;

      // Act: panggil fungsi formatRupiah
      final result = CurrencyFormatter.formatRupiah(amount);

      // Assert: pastikan format jutaan terbaca dengan benar
      expect(result, equals('Rp 1.250.000'));
    });
  });
}
