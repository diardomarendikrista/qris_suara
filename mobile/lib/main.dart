import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'viewmodels/cashier_viewmodel.dart';
import 'viewmodels/history_viewmodel.dart';
import 'viewmodels/settings_viewmodel.dart';
import 'views/main_shell_page.dart';

/// Entry point aplikasi Flutter.
void main() {
  // Pastikan binding Flutter siap sebelum inisialisasi plugin lokal (SQLite/SharedPrefs).
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SuaraQrisApp());
}

/// Root widget aplikasi SuaraQRIS dengan arsitektur MVVM + Provider.
class SuaraQrisApp extends StatelessWidget {
  const SuaraQrisApp({super.key});

  @override
  Widget build(BuildContext context) {
    // MultiProvider mendaftarkan semua ViewModel agar bisa diakses oleh View
    // menggunakan Consumer<ViewModel> atau context.read<ViewModel>().
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CashierViewModel()..initialize()),
        ChangeNotifierProvider(
          create: (_) => HistoryViewModel()..loadHistory(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsViewModel()..loadSettings(),
        ),
      ],
      child: MaterialApp(
        title: 'SuaraQRIS',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: const MainShellPage(),
      ),
    );
  }
}
