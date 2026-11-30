import 'sold_item.dart';

/// Entity untuk satu transaksi QRIS masuk beserta daftar barang terjual.
///
/// Menyediakan kalkulasi bisnis inti seperti total harga barang ([itemsTotal])
/// dan pengecekan selisih nominal ([discrepancy] / Delta) terhadap [grossAmount].
class QrisTransaction {
  final String id;
  final int grossAmount;
  final String issuer;
  final DateTime timestamp;
  final List<SoldItem> items;

  const QrisTransaction({
    required this.id,
    required this.grossAmount,
    required this.issuer,
    required this.timestamp,
    this.items = const [],
  });

  /// Bernilai `true` jika pedagang sudah mencatat minimal satu barang.
  bool get isRecorded => items.isNotEmpty;

  /// Total harga seluruh barang yang dicatat: sum(qty * unitPrice).
  int get itemsTotal => items.fold(0, (sum, item) => sum + item.subtotal);

  /// Selisih nominal: grossAmount - itemsTotal.
  /// Nilai negatif berarti total harga barang lebih besar dari uang masuk (kurang bayar).
  int get discrepancy => grossAmount - itemsTotal;

  /// Bernilai `true` jika barang sudah dicatat tetapi ada selisih nominal (Delta != 0).
  bool get hasDiscrepancy => isRecorded && discrepancy != 0;

  /// Bernilai `true` jika pembeli kurang bayar (grossAmount < itemsTotal).
  bool get isUnderpaid => isRecorded && discrepancy < 0;

  /// Mengubah entity [QrisTransaction] menjadi Map untuk tabel SQLite `transactions`.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'gross_amount': grossAmount,
      'issuer': issuer,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Membentuk entity [QrisTransaction] dari baris SQLite beserta daftar [items]-nya.
  factory QrisTransaction.fromMap(
    Map<String, dynamic> map, {
    List<SoldItem> items = const [],
  }) {
    return QrisTransaction(
      id: map['id'] as String,
      grossAmount: map['gross_amount'] as int,
      issuer: map['issuer'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      items: items,
    );
  }

  QrisTransaction copyWith({
    String? id,
    int? grossAmount,
    String? issuer,
    DateTime? timestamp,
    List<SoldItem>? items,
  }) {
    return QrisTransaction(
      id: id ?? this.id,
      grossAmount: grossAmount ?? this.grossAmount,
      issuer: issuer ?? this.issuer,
      timestamp: timestamp ?? this.timestamp,
      items: items ?? this.items,
    );
  }
}
