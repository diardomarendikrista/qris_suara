/// Entity untuk satu item barang yang terjual pada transaksi QRIS.
class SoldItem {
  final int? id;
  final String transactionId;
  final String name;
  final int qty;
  final int unitPrice;
  final String category;
  final String note;

  const SoldItem({
    this.id,
    required this.transactionId,
    required this.name,
    required this.qty,
    required this.unitPrice,
    this.category = '',
    this.note = '',
  });

  /// Total harga untuk item ini (`qty * unitPrice`).
  int get subtotal => qty * unitPrice;

  /// Mengubah entity [SoldItem] menjadi Map untuk disimpan ke tabel SQLite `sold_items`.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'transaction_id': transactionId,
      'name': name,
      'qty': qty,
      'unit_price': unitPrice,
      'category': category,
      'note': note,
    };
  }

  /// Membentuk entity [SoldItem] dari baris hasil query SQLite.
  factory SoldItem.fromMap(Map<String, dynamic> map) {
    return SoldItem(
      id: map['id'] as int?,
      transactionId: map['transaction_id'] as String,
      name: map['name'] as String,
      qty: map['qty'] as int,
      unitPrice: map['unit_price'] as int,
      category: (map['category'] as String?) ?? '',
      note: (map['note'] as String?) ?? '',
    );
  }

  SoldItem copyWith({
    int? id,
    String? transactionId,
    String? name,
    int? qty,
    int? unitPrice,
    String? category,
    String? note,
  }) {
    return SoldItem(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      name: name ?? this.name,
      qty: qty ?? this.qty,
      unitPrice: unitPrice ?? this.unitPrice,
      category: category ?? this.category,
      note: note ?? this.note,
    );
  }
}
