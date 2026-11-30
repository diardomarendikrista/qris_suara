import 'package:flutter/material.dart';

/// Menampilkan bottom sheet placeholder saat tombol **Dikte Barang** ditekan.
///
/// Memberikan contoh ucapan kepada pedagang sekaligus info bahwa integrasi
/// Speech-to-Text + Gemini AI belum diimplementasikan pada tahap ini.
Future<void> showVoiceDictationPlaceholder(
  BuildContext context, {
  required VoidCallback onManualFallback,
}) {
  return showModalBottomSheet<void>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.teal.shade50,
                  child: Icon(Icons.mic_none, color: Colors.teal.shade800),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Dikte Barang via Suara',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.teal.shade100),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Contoh ucapan:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '"2 Kentang goreng tiga puluh ribu, 3 sosis bakar dua puluh lima ribu"',
                    style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Fitur rekam suara (STT + Gemini AI) belum diimplementasikan. Silakan gunakan Input Manual untuk mencatat barang saat ini.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    child: const Text('Tutup'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      onManualFallback();
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Input Manual'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
