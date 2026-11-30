import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Singleton helper untuk mengelola koneksi dan skema database SQLite lokal.
class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  /// Mengembalikan instance database SQLite (lazy-initialized).
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Membuka file database `suara_qris.db` di penyimpanan lokal perangkat mobile.
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'suara_qris.db');

    return openDatabase(
      fullPath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  /// Membuat skema tabel `transactions` dan `sold_items` saat DB pertama kali dibuat.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        gross_amount INTEGER NOT NULL,
        issuer TEXT NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sold_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id TEXT NOT NULL,
        name TEXT NOT NULL,
        qty INTEGER NOT NULL,
        unit_price INTEGER NOT NULL,
        category TEXT NOT NULL,
        note TEXT NOT NULL,
        FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE
      )
    ''');

    await _seedInitialData(db);
  }

  /// Mengisi 3 data transaksi contoh awal agar halaman Kasir langsung bisa dicoba.
  Future<void> _seedInitialData(Database db) async {
    final now = DateTime.now();

    final seeds = [
      {
        'id': 'QRIS-003',
        'gross_amount': 55000,
        'issuer': 'GoPay',
        'timestamp': now.subtract(const Duration(minutes: 4)).toIso8601String(),
      },
      {
        'id': 'QRIS-002',
        'gross_amount': 40000,
        'issuer': 'Dana',
        'timestamp': now
            .subtract(const Duration(minutes: 12))
            .toIso8601String(),
      },
      {
        'id': 'QRIS-001',
        'gross_amount': 30000,
        'issuer': 'BCA QRIS',
        'timestamp': now
            .subtract(const Duration(minutes: 25))
            .toIso8601String(),
      },
    ];

    for (final tx in seeds) {
      await db.insert('transactions', tx);
    }

    await db.insert('sold_items', {
      'transaction_id': 'QRIS-001',
      'name': 'Kentang Frozen 1kg',
      'qty': 1,
      'unit_price': 30000,
      'category': 'Frozen Food',
      'note': 'Bungkus es batu',
    });
  }
}
