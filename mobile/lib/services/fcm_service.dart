import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import '../models/qris_transaction.dart';
import '../repositories/transaction_repository.dart';

/// Handler background message FCM (harus berupa fungsi top-level).
/// Menyimpan transaksi QRIS ke SQLite meskipun aplikasi sedang tertutup/background.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp();
    final parsed = FcmService.extractQrisPayload(message);
    if (parsed != null) {
      await TransactionRepository().insertTransactionIfAbsent(
        QrisTransaction(
          id: parsed.id,
          grossAmount: parsed.grossAmount,
          issuer: parsed.issuer,
          timestamp: DateTime.now(),
        ),
      );
    }
  } catch (_) {
    // Abaikan jika Firebase/SQLite belum siap pada platform ini.
  }
}

/// Service untuk menerima push notification QRIS masuk melalui Firebase Cloud Messaging (FCM).
class FcmService {
  static const String qrisTopic = 'qris_alerts';

  bool _initialized = false;

  /// Menginisialisasi Firebase, meminta izin notifikasi, dan berlangganan topik `qris_alerts`.
  ///
  /// Aman dipanggil meskipun `google-services.json` belum dipasang (tidak akan membuat aplikasi crash).
  Future<void> initialize({
    required void Function(String id, int grossAmount, String issuer)
    onQrisReceived,
  }) async {
    if (_initialized) return;

    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;

      await messaging.requestPermission(alert: true, badge: true, sound: true);

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      await messaging.subscribeToTopic(qrisTopic);

      // Tangani notifikasi jika aplikasi dibuka dari kondisi tertutup (terminated).
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleRemoteMessage(initialMessage, onQrisReceived);
      }

      // Tangani notifikasi saat aplikasi sedang terbuka (foreground).
      FirebaseMessaging.onMessage.listen((message) {
        _handleRemoteMessage(message, onQrisReceived);
      });

      // Tangani notifikasi saat pengguna membuka aplikasi dari notifikasi.
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _handleRemoteMessage(message, onQrisReceived);
      });

      _initialized = true;
    } catch (e) {
      debugPrint('FCM belum aktif (periksa google-services.json): $e');
    }
  }

  /// Mengekstrak payload transaksi QRIS dari data pesan FCM.
  static ({String id, int grossAmount, String issuer})? extractQrisPayload(
    RemoteMessage message,
  ) {
    final data = message.data;
    final id = (data['order_id'] ?? data['id'] ?? '').toString().trim();
    final rawAmount = data['gross_amount']?.toString() ?? '0';
    // Midtrans terkadang mengirim nominal desimal seperti "50000.00".
    final amount = double.tryParse(rawAmount)?.round() ?? 0;
    final issuer = (data['issuer'] ?? 'QRIS').toString().trim();

    if (id.isEmpty || amount <= 0) return null;
    return (
      id: id,
      grossAmount: amount,
      issuer: issuer.isEmpty ? 'QRIS' : issuer,
    );
  }

  /// Meneruskan payload transaksi QRIS yang valid ke callback aplikasi.
  static void _handleRemoteMessage(
    RemoteMessage message,
    void Function(String id, int grossAmount, String issuer) onQrisReceived,
  ) {
    final parsed = extractQrisPayload(message);
    if (parsed == null) return;
    onQrisReceived(parsed.id, parsed.grossAmount, parsed.issuer);
  }
}
