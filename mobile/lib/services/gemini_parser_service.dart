import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/sold_item.dart';

/// Service untuk mengubah teks ucapan kasir menjadi daftar [SoldItem]
/// menggunakan Google Gemini Flash API.
class GeminiParserService {
  final http.Client _client;

  GeminiParserService({http.Client? client})
      : _client = client ?? http.Client();

  /// Mengirim teks hasil Speech-to-Text ke Gemini API dan mengembalikan daftar barang.
  ///
  /// Melempar [ArgumentError] jika teks kosong atau API key belum diisi.
  /// Melempar [Exception] jika permintaan HTTP gagal atau respons tidak valid.
  Future<List<SoldItem>> parseSpokenItems({
    required String spokenText,
    required String transactionId,
    required String apiKey,
    int? grossAmount,
  }) async {
    final trimmedText = spokenText.trim();
    final trimmedKey = apiKey.trim();

    if (trimmedText.isEmpty) {
      throw ArgumentError('Teks ucapan tidak boleh kosong.');
    }
    if (trimmedKey.isEmpty) {
      throw ArgumentError(
        'Gemini API Key belum diisi. Silakan atur di halaman Pengaturan.',
      );
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$trimmedKey',
    );

    final grossHint = (grossAmount != null && grossAmount > 0)
        ? '- Total uang QRIS yang masuk untuk transaksi ini adalah Rp $grossAmount. Jika kasir TIDAK menyebut harga dan hanya ada 1 jenis barang, gunakan Rp $grossAmount dibagi qty sebagai unit_price.\n'
        : '';

    final prompt = '''
Kamu adalah asisten pembukuan kasir UMKM Indonesia.
Ekstrak daftar barang terjual dari kalimat kasir berikut menjadi JSON array murni tanpa teks tambahan.
Format setiap objek:
{"name": "string", "qty": integer, "unit_price": integer, "category": "string"}
Catatan:
- Jika harga yang disebut adalah harga satuan, masukkan langsung ke unit_price (dalam Rupiah, integer).
$grossHint- Jika tidak ada kategori yang jelas, isi "".
- Jangan sertakan markdown atau penjelasan lain, hanya JSON array.

Kalimat kasir: "$trimmedText"
''';

    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.1,
          'responseMimeType': 'application/json',
        },
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Gagal memanggil Gemini API (status ${response.statusCode}): ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw const FormatException('Respons Gemini tidak memiliki kandidat.');
    }

    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    final rawText = parts != null && parts.isNotEmpty
        ? (parts.first['text'] as String? ?? '')
        : '';

    return parseItemsFromResponseText(
      rawText,
      transactionId,
      grossAmount: grossAmount,
    );
  }

  /// Mem-parsing string JSON (termasuk jika dibungkus code block markdown)
  /// menjadi daftar [SoldItem].
  static List<SoldItem> parseItemsFromResponseText(
    String rawText,
    String transactionId, {
    int? grossAmount,
  }) {
    // Bersihkan pembungkus markdown ```json ... ``` jika model tetap menyertakannya.
    var cleaned = rawText.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    final decoded = jsonDecode(cleaned);
    if (decoded is! List) {
      throw const FormatException('Format JSON dari Gemini harus berupa array.');
    }

    final items = <SoldItem>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      final name = (entry['name'] as String? ?? '').trim();
      final qty = (entry['qty'] as num?)?.toInt() ?? 1;
      final unitPrice = (entry['unit_price'] as num?)?.toInt() ?? 0;
      final category = (entry['category'] as String? ?? '').trim();

      if (name.isEmpty || qty <= 0 || unitPrice < 0) continue;

      items.add(
        SoldItem(
          transactionId: transactionId,
          name: name,
          qty: qty,
          unitPrice: unitPrice,
          category: category,
        ),
      );
    }

    // Jika hanya 1 jenis barang dan harga tidak disebut (unitPrice == 0),
    // otomatis gunakan nominal transaksi QRIS dibagi qty.
    if (items.length == 1 &&
        items.first.unitPrice == 0 &&
        grossAmount != null &&
        grossAmount > 0) {
      final only = items.first;
      items[0] = only.copyWith(unitPrice: grossAmount ~/ only.qty);
    }

    return items;
  }
}
