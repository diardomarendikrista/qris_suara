import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/qris_transaction.dart';
import '../models/sold_item.dart';
import '../services/gemini_parser_service.dart';
import '../utils/currency_formatter.dart';
import '../viewmodels/settings_viewmodel.dart';

/// Menampilkan bottom sheet dikte suara kasir menggunakan `speech_to_text`
/// dan parsing otomatis daftar barang via Google Gemini Flash API.
Future<void> showVoiceDictationSheet(
  BuildContext context, {
  required QrisTransaction transaction,
  required Future<void> Function(List<SoldItem> items) onItemsParsed,
  required VoidCallback onManualFallback,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) {
      return _VoiceDictationContent(
        transaction: transaction,
        onItemsParsed: onItemsParsed,
        onManualFallback: onManualFallback,
      );
    },
  );
}

class _VoiceDictationContent extends StatefulWidget {
  final QrisTransaction transaction;
  final Future<void> Function(List<SoldItem> items) onItemsParsed;
  final VoidCallback onManualFallback;

  const _VoiceDictationContent({
    required this.transaction,
    required this.onItemsParsed,
    required this.onManualFallback,
  });

  @override
  State<_VoiceDictationContent> createState() => _VoiceDictationContentState();
}

class _VoiceDictationContentState extends State<_VoiceDictationContent> {
  final SpeechToText _speech = SpeechToText();
  final TextEditingController _transcriptController = TextEditingController();
  final GeminiParserService _geminiParser = GeminiParserService();

  bool _speechAvailable = false;
  bool _isListening = false;
  bool _isProcessing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  /// Menginisialisasi engine Speech-to-Text perangkat.
  Future<void> _initSpeech() async {
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _isListening = false;
            _statusMessage = 'Error mikrofon: ${error.errorMsg}';
          });
        },
      );
      if (mounted) {
        setState(() => _speechAvailable = available);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _speechAvailable = false;
          _statusMessage =
              'Mikrofon tidak tersedia di perangkat ini. Anda tetap bisa mengetik kalimat dikte di bawah.';
        });
      }
    }
  }

  /// Memulai atau menghentikan rekaman suara Bahasa Indonesia.
  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    if (!_speechAvailable) {
      setState(() {
        _statusMessage =
            'Speech-to-Text belum siap atau izin mikrofon ditolak.';
      });
      return;
    }

    setState(() {
      _statusMessage = 'Mendengarkan... silakan ucapkan barang terjual.';
      _isListening = true;
    });

    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: 'id_ID',
        listenMode: ListenMode.dictation,
        partialResults: true,
      ),
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _transcriptController.text = result.recognizedWords;
        });
      },
    );
  }

  /// Mengirim teks transkrip ke Gemini AI lalu menyimpan daftar barang hasil parsing.
  Future<void> _processWithGemini() async {
    final apiKey = context.read<SettingsViewModel>().settings.geminiApiKey;

    if (_isListening) {
      await _speech.stop();
      if (!mounted) return;
      setState(() => _isListening = false);
    }

    final text = _transcriptController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _statusMessage = 'Ucapkan atau ketik daftar barang terlebih dahulu.';
      });
      return;
    }

    if (apiKey.trim().isEmpty) {
      setState(() {
        _statusMessage =
            'Gemini API Key belum diisi. Silakan atur di tab Pengaturan.';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _statusMessage = 'Memproses daftar barang dengan Gemini AI...';
    });

    try {
      final items = await _geminiParser.parseSpokenItems(
        spokenText: text,
        transactionId: widget.transaction.id,
        apiKey: apiKey,
        grossAmount: widget.transaction.grossAmount,
      );

      if (items.isEmpty) {
        setState(() {
          _isProcessing = false;
          _statusMessage =
              'AI tidak menemukan barang yang valid. Coba ulangi atau gunakan Input Manual.';
        });
        return;
      }

      await widget.onItemsParsed(items);

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${items.length} barang berhasil dicatat via Dikte AI',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _statusMessage = 'Gagal memproses AI: $e';
      });
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _transcriptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                backgroundColor: _isListening
                    ? Colors.red.shade50
                    : Colors.teal.shade50,
                child: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: _isListening
                      ? Colors.red.shade700
                      : Colors.teal.shade800,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dikte Barang via Suara (AI)',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${widget.transaction.id} • ${CurrencyFormatter.formatRupiah(widget.transaction.grossAmount)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _transcriptController,
            maxLines: 3,
            enabled: !_isProcessing,
            decoration: const InputDecoration(
              labelText: 'Hasil rekaman suara / ketik manual',
              hintText:
                  'Contoh: 2 kentang goreng lima belas ribu, 1 es teh lima ribu',
              border: OutlineInputBorder(),
            ),
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _statusMessage!,
              style: TextStyle(
                fontSize: 12,
                color: _statusMessage!.startsWith('Gagal') ||
                        _statusMessage!.startsWith('Error') ||
                        _statusMessage!.contains('belum')
                    ? Colors.red.shade700
                    : Colors.teal.shade800,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isProcessing ? null : _toggleListening,
                  icon: Icon(_isListening ? Icons.stop : Icons.mic),
                  label: Text(_isListening ? 'Hentikan' : 'Rekam Suara'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isProcessing ? null : _processWithGemini,
                  icon: _isProcessing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_awesome, size: 18),
                  label: Text(_isProcessing ? 'Memproses...' : 'Proses AI'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _isProcessing
                ? null
                : () {
                    Navigator.pop(context);
                    widget.onManualFallback();
                  },
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Gunakan Input Manual'),
          ),
        ],
      ),
    );
  }
}
