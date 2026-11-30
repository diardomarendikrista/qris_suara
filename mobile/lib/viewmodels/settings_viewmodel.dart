import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../repositories/settings_repository.dart';

/// ViewModel untuk Halaman Pengaturan Dinamis (`GEMINI_API_KEY`) (US-04).
class SettingsViewModel extends ChangeNotifier {
  final SettingsRepository _settingsRepository;

  AppSettings _settings = const AppSettings();
  bool _isLoading = false;
  bool _isSaving = false;

  SettingsViewModel({SettingsRepository? settingsRepository})
    : _settingsRepository = settingsRepository ?? SettingsRepository();

  AppSettings get settings => _settings;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  /// Memuat pengaturan awal dari [SettingsRepository] lalu memberi tahu View.
  Future<void> loadSettings() async {
    _isLoading = true;
    notifyListeners();

    try {
      _settings = await _settingsRepository.loadSettings();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menyimpan perubahan `GEMINI_API_KEY` ke penyimpanan lokal dan memperbarui state.
  Future<void> saveGeminiApiKey(String apiKey) async {
    _isSaving = true;
    notifyListeners();

    try {
      await _settingsRepository.saveGeminiApiKey(apiKey);
      _settings = _settings.copyWith(geminiApiKey: apiKey.trim());
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
