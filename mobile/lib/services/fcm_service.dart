import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Handler background message FCM (harus berupa fungsi top-level).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Abaikan jika Firebase belum dikonfigurasi pada platform ini.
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
  static void _handleRemoteMessage(
    RemoteMessage message,
    void Function(String id, int grossAmount, String issuer) onQrisReceived,
  ) {
    final data = message.data;
    final id = (data['order_id'] ?? data['id'] ?? '').toString().trim();
    final rawAmount = data['gross_amount']?.toString() ?? '0';
    // Midtrans terkadang mengirim nominal desimal seperti "50000.00".
    final amount = double.tryParse(rawAmount)?.round() ?? 0;
    final issuer = (data['issuer'] ?? 'QRIS').toString().trim();

    if (id.isEmpty || amount <= 0) return;
    onQrisReceived(id, amount, issuer.isEmpty ? 'QRIS' : issuer);
  }
}
