import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/settings_viewmodel.dart';

/// Halaman Pengaturan Dinamis untuk menyimpan `GEMINI_API_KEY` secara lokal (US-04).
///
/// Menggunakan [Consumer<SettingsViewModel>] agar status kunci AI langsung terbarui.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _apiKeyController = TextEditingController();
  bool _obscureKey = true;
  bool _initializedText = false;

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  /// Memvalidasi input API Key lalu menyimpannya melalui [SettingsViewModel].
  Future<void> _saveKey(SettingsViewModel vm) async {
    if (!_formKey.currentState!.validate()) return;
    await vm.saveGeminiApiKey(_apiKeyController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Gemini API Key berhasil disimpan di penyimpanan lokal.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsViewModel>(
      builder: (context, vm, _) {
        if (!vm.isLoading && !_initializedText) {
          _apiKeyController.text = vm.settings.geminiApiKey;
          _initializedText = true;
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Pengaturan')),
          body: vm.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: ListTile(
                          leading: Icon(
                            vm.settings.hasGeminiApiKey
                                ? Icons.verified_user
                                : Icons.key_off,
                            color: vm.settings.hasGeminiApiKey
                                ? Colors.green
                                : Colors.orange,
                          ),
                          title: Text(
                            vm.settings.hasGeminiApiKey
                                ? 'Gemini API Key Terpasang'
                                : 'Gemini API Key Belum Diatur',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            'Digunakan untuk merapikan hasil suara Speech-to-Text menjadi daftar barang JSON.',
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _apiKeyController,
                              obscureText: _obscureKey,
                              decoration: InputDecoration(
                                labelText: 'Google Gemini API Key',
                                hintText: 'AIzaSy...',
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureKey
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                  ),
                                  onPressed: () {
                                    setState(() => _obscureKey = !_obscureKey);
                                  },
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Masukkan Gemini API Key terlebih dahulu';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: vm.isSaving
                                  ? null
                                  : () => _saveKey(vm),
                              icon: const Icon(Icons.save_outlined),
                              label: Text(
                                vm.isSaving ? 'Menyimpan...' : 'Simpan API Key',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Catatan saat ini:\n'
                          '• Settingan hanya UI saja, fitur belum jadi\n'
                          '• Konfigurasi server developer (BACKEND_URL) dikunci di .env.\n'
                          '• Gemini API Key disimpan dinamis di SharedPreferences agar pengguna dapat mengganti kuota AI Studio tanpa rebuild aplikasi.',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
