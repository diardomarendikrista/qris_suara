import 'package:sqflite/sqflite.dart';

import '../models/qris_transaction.dart';
import '../models/sold_item.dart';
import 'database_helper.dart';

/// Repository yang menangani seluruh operasi CRUD transaksi QRIS dan barang terjual
/// pada database SQLite lokal.
class TransactionRepository {
  final DatabaseHelper _dbHelper;

  TransactionRepository({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Mengambil seluruh transaksi beserta daftar barangnya, urut dari terbaru.
  Future<List<QrisTransaction>> getAllTransactions() async {
    final db = await _dbHelper.database;
    final txRows = await db.query('transactions', orderBy: 'timestamp DESC');
    return _hydrateTransactions(db, txRows);
  }

  /// Mengambil transaksi pada tanggal tertentu (berdasarkan hari kalender lokal).
  Future<List<QrisTransaction>> getTransactionsByDate(DateTime date) async {
    final db = await _dbHelper.database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final txRows = await db.query(
      'transactions',
      where: 'timestamp >= ? AND timestamp < ?',
      whereArgs: [startOfDay.toIso8601String(), endOfDay.toIso8601String()],
      orderBy: 'timestamp DESC',
    );
    return _hydrateTransactions(db, txRows);
  }

  /// Menambahkan transaksi QRIS baru ke SQLite hanya jika ID belum ada (aman untuk background FCM).
  Future<void> insertTransactionIfAbsent(QrisTransaction transaction) async {
    final db = await _dbHelper.database;
    await db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Menambahkan transaksi QRIS baru ke SQLite (beserta item jika ada).
  Future<void> insertTransaction(QrisTransaction transaction) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'transactions',
        transaction.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final item in transaction.items) {
        await txn.insert('sold_items', item.toMap());
      }
    });
  }

  /// Memperbarui daftar barang terjual pada satu transaksi (replace items).
  Future<void> updateTransactionItems(
    String transactionId,
    List<SoldItem> items,
  ) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete(
        'sold_items',
        where: 'transaction_id = ?',
        whereArgs: [transactionId],
      );
      for (final item in items) {
        await txn.insert(
          'sold_items',
          item.copyWith(transactionId: transactionId).toMap(),
        );
      }
    });
  }

  /// Menghapus transaksi beserta seluruh item barang terkait (cascade).
  Future<void> deleteTransaction(String id) async {
    final db = await _dbHelper.database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  /// Menggabungkan baris tabel `transactions` dengan daftar `sold_items` milik masing-masing transaksi.
  Future<List<QrisTransaction>> _hydrateTransactions(
    Database db,
    List<Map<String, dynamic>> txRows,
  ) async {
    if (txRows.isEmpty) return [];

    final itemRows = await db.query('sold_items', orderBy: 'id ASC');
    final itemsByTxId = <String, List<SoldItem>>{};

    for (final row in itemRows) {
      final item = SoldItem.fromMap(row);
      itemsByTxId.putIfAbsent(item.transactionId, () => []).add(item);
    }

    return txRows.map((row) {
      final id = row['id'] as String;
      return QrisTransaction.fromMap(row, items: itemsByTxId[id] ?? const []);
    }).toList();
  }
}
