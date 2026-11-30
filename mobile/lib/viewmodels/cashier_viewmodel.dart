import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/qris_transaction.dart';
import '../models/sold_item.dart';
import '../repositories/settings_repository.dart';
import '../repositories/transaction_repository.dart';

/// ViewModel untuk Halaman Kasir Utama (US-01, US-02, US-03).
///
/// Mengelola state daftar transaksi QRIS aktif, status Mode Kasir (Wakelock + TTS),
/// serta operasi CRUD melalui [TransactionRepository].
class CashierViewModel extends ChangeNotifier {
  final TransactionRepository _transactionRepository;
  final SettingsRepository _settingsRepository;
  final FlutterTts _tts = FlutterTts();

  List<QrisTransaction> _transactions = [];
  bool _isLoading = false;
  bool _isCashierModeActive = false;
  bool _useSecondSimPreset = false;
  Future<void> _ttsQueue = Future.value();
  String? _errorMessage;

  CashierViewModel({
    TransactionRepository? transactionRepository,
    SettingsRepository? settingsRepository,
  }) : _transactionRepository =
           transactionRepository ?? TransactionRepository(),
       _settingsRepository = settingsRepository ?? SettingsRepository();

  List<QrisTransaction> get transactions => List.unmodifiable(_transactions);
  bool get isLoading => _isLoading;
  bool get isCashierModeActive => _isCashierModeActive;
  String? get errorMessage => _errorMessage;

  int get totalOmzet =>
      _transactions.fold(0, (sum, tx) => sum + tx.grossAmount);

  int get unrecordedCount => _transactions.where((tx) => !tx.isRecorded).length;

  int get discrepancyCount =>
      _transactions.where((tx) => tx.hasDiscrepancy).length;

  /// Memuat data transaksi dan status Mode Kasir dari penyimpanan lokal.
  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final settings = await _settingsRepository.loadSettings();
      _isCashierModeActive = settings.isCashierModeActive;
      await _applyWakelock(_isCashierModeActive);
      await _configureTts();
      _transactions = await _transactionRepository.getTransactionsByDate(
        DateTime.now(),
      );
    } catch (e) {
      _errorMessage = 'Gagal memuat data kasir: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memuat ulang daftar transaksi hari ini dari SQLite.
  Future<void> refreshTransactions() async {
    try {
      _transactions = await _transactionRepository.getTransactionsByDate(
        DateTime.now(),
      );
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal menyegarkan transaksi: $e';
      notifyListeners();
    }
  }

  /// Mengaktifkan atau menonaktifkan Mode Kasir (Soundbox + Wakelock).
  Future<void> toggleCashierMode() async {
    _isCashierModeActive = !_isCashierModeActive;
    notifyListeners();

    await _settingsRepository.saveCashierMode(_isCashierModeActive);
    await _applyWakelock(_isCashierModeActive);
  }

  /// Simulasi transaksi QRIS masuk bergantian (35.000 OVO & 50.000 GoPay).
  Future<QrisTransaction?> simulateIncomingQris({
    int? amount,
    String? issuer,
  }) async {
    try {
      final resolvedAmount = amount ?? (_useSecondSimPreset ? 50000 : 35000);
      final resolvedIssuer = issuer ?? (_useSecondSimPreset ? 'GoPay' : 'OVO');
      if (amount == null && issuer == null) {
        _useSecondSimPreset = !_useSecondSimPreset;
      }

      final maxNum = _transactions.fold<int>(0, (maxVal, tx) {
        final match = RegExp(r'QRIS-(\d+)').firstMatch(tx.id);
        final numVal = int.tryParse(match?.group(1) ?? '') ?? 0;
        return numVal > maxVal ? numVal : maxVal;
      });
      final id = 'QRIS-${(maxNum + 1).toString().padLeft(3, '0')}';

      final newTx = QrisTransaction(
        id: id,
        grossAmount: resolvedAmount,
        issuer: resolvedIssuer,
        timestamp: DateTime.now(),
      );

      await _transactionRepository.insertTransaction(newTx);
      _transactions = await _transactionRepository.getTransactionsByDate(
        DateTime.now(),
      );
      _errorMessage = null;
      notifyListeners();

      // Masukkan ke antrean TTS tanpa menahan UI agar klik beruntun tetap responsif.
      speakTransaction(newTx);

      return newTx;
    } catch (e) {
      _errorMessage = 'Gagal menambah simulasi QRIS: $e';
      notifyListeners();
      return null;
    }
  }

  /// Menyimpan atau memperbarui rincian barang terjual pada suatu transaksi.
  Future<void> saveTransactionItems(
    String transactionId,
    List<SoldItem> items,
  ) async {
    await _transactionRepository.updateTransactionItems(transactionId, items);
    _transactions = await _transactionRepository.getTransactionsByDate(
      DateTime.now(),
    );
    notifyListeners();
  }

  /// Menghapus transaksi dari SQLite.
  Future<void> deleteTransaction(String id) async {
    await _transactionRepository.deleteTransaction(id);
    _transactions = await _transactionRepository.getTransactionsByDate(
      DateTime.now(),
    );
    notifyListeners();
  }

  /// Membacakan nominal uang masuk secara berurutan (antrean) menggunakan TTS.
  Future<void> speakTransaction(QrisTransaction tx) {
    _ttsQueue = _ttsQueue.then((_) async {
      try {
        await _tts.speak(
          'Uang masuk ${tx.grossAmount} rupiah melalui ${tx.issuer}',
        );
      } catch (_) {
        // Diabaikan jika berjalan di platform/test tanpa engine TTS.
      }
    });
    return _ttsQueue;
  }

  /// Mengatur bahasa Indonesia dan mode tunggu selesai agar antrean TTS berjalan berurutan.
  Future<void> _configureTts() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.5);
    } catch (_) {
      // Diabaikan jika platform tidak mendukung konfigurasi TTS.
    }
  }

  /// Mengaktifkan atau mematikan Wakelock agar layar HP tetap menyala di Mode Jaga Kasir.
  Future<void> _applyWakelock(bool enable) async {
    try {
      await WakelockPlus.toggle(enable: enable);
    } catch (_) {
      // Diabaikan pada unit test atau platform non-mobile.
    }
  }
}
