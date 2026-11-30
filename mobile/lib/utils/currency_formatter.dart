import 'package:intl/intl.dart';

/// Helper pemformatan mata uang Rupiah yang dipakai bersama di seluruh layer UI.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  /// Memformat angka integer menjadi string Rupiah (contoh: `Rp 55.000`).
  static String formatRupiah(int amount) => _idrFormat.format(amount);
}
