import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'log_monitoring_screen.dart';
import 'settings_screen.dart';
import '../widgets/custom_bottom_nav.dart';
import '../widgets/app_colors.dart';

/// Layar utama dengan IndexedStack dan CustomBottomNav.
/// Menggunakan IndexedStack agar state tiap halaman tidak di-rebuild saat pindah tab.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  // IndexedStack tetap menjaga state setiap halaman
  static const List<Widget> _pages = [
    DashboardScreen(),
    LogMonitoringScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}
