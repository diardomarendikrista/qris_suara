import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Repository untuk membaca dan menyimpan pengaturan lokal menggunakan SharedPreferences.
class SettingsRepository {
  static const String _geminiApiKeyPref = 'gemini_api_key';
  static const String _cashierModePref = 'cashier_mode_active';

  /// Membaca konfigurasi [AppSettings] yang tersimpan di penyimpanan lokal HP.
  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(
      geminiApiKey: prefs.getString(_geminiApiKeyPref) ?? '',
      isCashierModeActive: prefs.getBool(_cashierModePref) ?? false,
    );
  }

  /// Menyimpan `GEMINI_API_KEY` dinamis dari halaman Pengaturan ke SharedPreferences.
  Future<void> saveGeminiApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_geminiApiKeyPref, apiKey.trim());
  }

  /// Menyimpan status toggle Mode Jaga Kasir (Wakelock) ke SharedPreferences.
  Future<void> saveCashierMode(bool isActive) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_cashierModePref, isActive);
  }
}
