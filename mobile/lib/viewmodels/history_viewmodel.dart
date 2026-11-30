import 'package:flutter/foundation.dart';

import '../models/qris_transaction.dart';
import '../repositories/transaction_repository.dart';

/// ViewModel untuk Halaman Riwayat Penjualan & Filter Tanggal (US-04).
class HistoryViewModel extends ChangeNotifier {
  final TransactionRepository _transactionRepository;

  List<QrisTransaction> _transactions = [];
  DateTime? _selectedDate;
  bool _isLoading = false;

  HistoryViewModel({TransactionRepository? transactionRepository})
    : _transactionRepository = transactionRepository ?? TransactionRepository();

  List<QrisTransaction> get transactions => List.unmodifiable(_transactions);
  DateTime? get selectedDate => _selectedDate;
  bool get isLoading => _isLoading;

  int get totalFilteredOmzet =>
      _transactions.fold(0, (sum, tx) => sum + tx.grossAmount);

  /// Memuat riwayat transaksi; jika [date] diisi, hanya menampilkan tanggal tersebut.
  Future<void> loadHistory({DateTime? date}) async {
    _isLoading = true;
    _selectedDate = date;
    notifyListeners();

    try {
      if (date == null) {
        _transactions = await _transactionRepository.getAllTransactions();
      } else {
        _transactions = await _transactionRepository.getTransactionsByDate(
          date,
        );
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menghapus filter tanggal dan memuat ulang seluruh riwayat transaksi.
  Future<void> clearFilter() async {
    await loadHistory(date: null);
  }

  /// Menghapus transaksi dari SQLite lalu memuat ulang daftar riwayat terfilter.
  Future<void> deleteTransaction(String id) async {
    await _transactionRepository.deleteTransaction(id);
    await loadHistory(date: _selectedDate);
  }
}
