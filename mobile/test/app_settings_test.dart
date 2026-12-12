import 'package:flutter_test/flutter_test.dart';
import 'package:qris_suara/models/app_settings.dart';

void main() {
  // Pengujian unit untuk model AppSettings (validasi API Key dan pembaruan immutable).
  group('AppSettings', () {
    test('hasGeminiApiKey bernilai false jika key kosong atau hanya spasi', () {
      // Arrange: siapkan pengaturan dengan API key kosong dan hanya spasi
      const emptySettings = AppSettings(geminiApiKey: '');
      const whitespaceSettings = AppSettings(geminiApiKey: '   ');

      // Act: cek status ketersediaan API key
      final hasEmpty = emptySettings.hasGeminiApiKey;
      final hasWhitespace = whitespaceSettings.hasGeminiApiKey;

      // Assert: keduanya harus mengembalikan false
      expect(hasEmpty, isFalse);
      expect(hasWhitespace, isFalse);
    });

    test('hasGeminiApiKey bernilai true jika key terisi valid', () {
      // Arrange: siapkan pengaturan dengan API key terisi
      const settings = AppSettings(geminiApiKey: 'AIzaSy-contoh-key');

      // Act: cek status ketersediaan API key
      final hasKey = settings.hasGeminiApiKey;

      // Assert: harus mengembalikan true
      expect(hasKey, isTrue);
    });

    test('copyWith memperbarui mode kasir tanpa menghapus API key', () {
      // Arrange: siapkan pengaturan awal
      const initial = AppSettings(
        geminiApiKey: 'AIzaSy-key',
        isCashierModeActive: false,
      );

      // Act: aktifkan mode kasir menggunakan copyWith
      final updated = initial.copyWith(isCashierModeActive: true);

      // Assert: mode kasir aktif dan API key tetap terjaga
      expect(updated.isCashierModeActive, isTrue);
      expect(updated.geminiApiKey, equals('AIzaSy-key'));
    });
  });
}
