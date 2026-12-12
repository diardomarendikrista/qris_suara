import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qris_suara/services/gemini_parser_service.dart';

void main() {
  // Pengujian unit untuk GeminiParserService (parsing JSON AI & validasi input).
  group('GeminiParserService.parseItemsFromResponseText', () {
    test('mem-parsing JSON array murni menjadi daftar SoldItem', () {
      // Arrange: siapkan respons JSON array valid dari Gemini
      const rawJson = '''
[
  {"name": "Kentang Goreng", "qty": 2, "unit_price": 15000, "category": "Frozen"},
  {"name": "Sosis Bakar", "qty": 3, "unit_price": 10000, "category": ""}
]
''';

      // Act: jalankan parser ke list SoldItem
      final items = GeminiParserService.parseItemsFromResponseText(
        rawJson,
        'QRIS-201',
      );

      // Assert: pastikan 2 item terbentuk sesuai data
      expect(items.length, equals(2));
      expect(items[0].transactionId, equals('QRIS-201'));
      expect(items[0].name, equals('Kentang Goreng'));
      expect(items[0].qty, equals(2));
      expect(items[0].unitPrice, equals(15000));
      expect(items[0].subtotal, equals(30000));
      expect(items[1].name, equals('Sosis Bakar'));
      expect(items[1].subtotal, equals(30000));
    });

    test('membersihkan pembungkus markdown code block sebelum parsing', () {
      // Arrange: siapkan respons yang masih dibungkus ```json ... ```
      const wrappedJson = '''```json
[{"name": "Es Teh", "qty": 4, "unit_price": 5000, "category": "Minuman"}]
```''';

      // Act: jalankan parser
      final items = GeminiParserService.parseItemsFromResponseText(
        wrappedJson,
        'QRIS-202',
      );

      // Assert: pastikan item tetap berhasil di-parse
      expect(items.length, equals(1));
      expect(items.first.name, equals('Es Teh'));
      expect(items.first.subtotal, equals(20000));
    });

    test('menggunakan grossAmount transaksi jika 1 barang tidak menyebut harga', () {
      // Arrange: siapkan respons Gemini dengan unit_price 0 pada transaksi Rp 35.000
      const rawJson =
          '[{"name": "Kentang Goreng", "qty": 1, "unit_price": 0, "category": ""}]';

      // Act: jalankan parser dengan grossAmount 35000
      final items = GeminiParserService.parseItemsFromResponseText(
        rawJson,
        'QRIS-205',
        grossAmount: 35000,
      );

      // Assert: unitPrice otomatis terisi 35000 sehingga tidak dianggap Rp 0
      expect(items.length, equals(1));
      expect(items.first.unitPrice, equals(35000));
      expect(items.first.subtotal, equals(35000));
    });
  });

  group('GeminiParserService.parseSpokenItems', () {
    test('melempar ArgumentError jika API key kosong', () async {
      // Arrange: siapkan service dengan teks ucapan valid tetapi API key kosong
      final service = GeminiParserService(
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      // Act & Assert: pastikan ArgumentError dilempar
      expect(
        () => service.parseSpokenItems(
          spokenText: '2 kentang goreng lima belas ribu',
          transactionId: 'QRIS-203',
          apiKey: '   ',
        ),
        throwsArgumentError,
      );
    });

    test('mengembalikan daftar SoldItem saat respons HTTP Gemini sukses', () async {
      // Arrange: siapkan MockClient yang mengembalikan format respons Gemini API
      final mockClient = MockClient((request) async {
        final payload = {
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text':
                        '[{"name": "Nugget", "qty": 2, "unit_price": 20000, "category": "Frozen"}]',
                  },
                ],
              },
            },
          ],
        };
        return http.Response(jsonEncode(payload), 200);
      });
      final service = GeminiParserService(client: mockClient);

      // Act: panggil parseSpokenItems dengan teks ucapan dan API key valid
      final items = await service.parseSpokenItems(
        spokenText: '2 nugget dua puluh ribu',
        transactionId: 'QRIS-204',
        apiKey: 'AIzaSy-dummy-key',
      );

      // Assert: pastikan hasil parsing sesuai respons mock
      expect(items.length, equals(1));
      expect(items.first.name, equals('Nugget'));
      expect(items.first.qty, equals(2));
      expect(items.first.unitPrice, equals(20000));
    });
  });
}
