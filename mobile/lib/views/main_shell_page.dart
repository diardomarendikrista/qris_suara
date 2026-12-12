import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/cashier_viewmodel.dart';
import '../viewmodels/history_viewmodel.dart';
import 'cashier_page.dart';
import 'history_page.dart';
import 'settings_page.dart';

/// Shell navigasi utama aplikasi SuaraQRIS (Kasir, Riwayat, Pengaturan).
class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage>
    with WidgetsBindingObserver {
  int _currentIndex = 0;

  static const _pages = [CashierPage(), HistoryPage(), SettingsPage()];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Segarkan daftar transaksi saat aplikasi kembali ke foreground
    // agar transaksi yang masuk lewat background FCM langsung tampil.
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<CashierViewModel>().refreshTransactions();
    }
  }

  /// Mengganti tab aktif dan menyegarkan ViewModel terkait agar data antar-halaman selalu sinkron.
  void _onDestinationSelected(int index) {
    setState(() => _currentIndex = index);
    if (index == 0) {
      context.read<CashierViewModel>().refreshTransactions();
    } else if (index == 1) {
      context.read<HistoryViewModel>().loadHistory(
        date: context.read<HistoryViewModel>().selectedDate,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale),
            label: 'Kasir',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
