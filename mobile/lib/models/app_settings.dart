/// Entity untuk pengaturan aplikasi yang disimpan secara lokal di HP.
class AppSettings {
  final String geminiApiKey;
  final bool isCashierModeActive;

  const AppSettings({this.geminiApiKey = '', this.isCashierModeActive = false});

  /// Bernilai `true` jika pengguna sudah mengisi Gemini API Key di Settings.
  bool get hasGeminiApiKey => geminiApiKey.trim().isNotEmpty;

  /// Menghasilkan salinan immutable [AppSettings] dengan nilai yang diperbarui.
  AppSettings copyWith({String? geminiApiKey, bool? isCashierModeActive}) {
    return AppSettings(
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      isCashierModeActive: isCashierModeActive ?? this.isCashierModeActive,
    );
  }
}
