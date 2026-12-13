import 'package:flutter/material.dart';

import 'dashboard_page.dart';
import 'transaksi_pos_page.dart';
import 'riwayat_transaksi_page.dart';
import 'profil_toko_page.dart';

// Kerangka navigasi responsif penuh (HP = Bottom Bar, Tablet/Laptop = Sidebar Kiri)
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  static const _bgLight = Color(0xFFF8FAFC);
  static const _surfaceWhite = Color(0xFFFFFFFF);
  static const _emeraldDark = Color(0xFF064E3B);
  static const _tealAccent = Color(0xFF0D9488);
  static const _mintSoft = Color(0xFFCCFBF1);
  static const _borderSoft = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF64748B);

  int _currentIndex = 0;

  Widget _halaman(int index) {
    switch (index) {
      case 0:
        return const DashboardPage();
      case 1:
        return const TransaksiPosPage();
      case 2:
        return const RiwayatTransaksiPage();
      default:
        return const ProfilTokoPage();
    }
  }

  Widget _buildBottomNavItem({
    required int index,
    required IconData iconOutlined,
    required IconData iconFilled,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _currentIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? _mintSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? iconFilled : iconOutlined,
                size: 22,
                color: isSelected ? _emeraldDark : _textMuted,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? _emeraldDark : _textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lebarLayar = MediaQuery.of(context).size.width;
    final isDesktop = lebarLayar >= 720;

    // Tampilan Laptop / Tablet / Desktop: Sidebar Samping + Layar Penuh
    if (isDesktop) {
      return Scaffold(
        backgroundColor: _bgLight,
        body: Row(
          children: [
            Container(
              width: lebarLayar >= 1100 ? 220 : 88,
              decoration: BoxDecoration(
                color: _surfaceWhite,
                border: const Border(
                  right: BorderSide(color: _borderSoft, width: 1.2),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _emeraldDark.withValues(alpha: 0.04),
                    blurRadius: 14,
                    offset: const Offset(2, 0),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    // Logo Apotek
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisAlignment: lebarLayar >= 1100
                            ? MainAxisAlignment.start
                            : MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: _mintSoft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _tealAccent.withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Icon(
                              Icons.local_pharmacy_rounded,
                              color: _emeraldDark,
                              size: 24,
                            ),
                          ),
                          if (lebarLayar >= 1100) ...[
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kasir Apotek',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      color: _textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'POS & Inventori',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _tealAccent,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Expanded(
                      child: NavigationRail(
                        extended: lebarLayar >= 1100,
                        backgroundColor: Colors.transparent,
                        selectedIndex: _currentIndex,
                        onDestinationSelected: (idx) =>
                            setState(() => _currentIndex = idx),
                        indicatorColor: _mintSoft,
                        selectedIconTheme: const IconThemeData(
                          color: _emeraldDark,
                          size: 24,
                        ),
                        unselectedIconTheme: const IconThemeData(
                          color: _textMuted,
                          size: 22,
                        ),
                        selectedLabelTextStyle: const TextStyle(
                          color: _emeraldDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        unselectedLabelTextStyle: const TextStyle(
                          color: _textMuted,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                        destinations: const [
                          NavigationRailDestination(
                            icon: Icon(Icons.medication_outlined),
                            selectedIcon: Icon(Icons.medication_rounded),
                            label: Text('Katalog Obat'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.point_of_sale_outlined),
                            selectedIcon: Icon(Icons.point_of_sale_rounded),
                            label: Text('Kasir POS'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.receipt_long_outlined),
                            selectedIcon: Icon(Icons.receipt_long_rounded),
                            label: Text('Riwayat'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.local_pharmacy_outlined),
                            selectedIcon: Icon(Icons.local_pharmacy_rounded),
                            label: Text('Apotek'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: _halaman(_currentIndex)),
          ],
        ),
      );
    }

    // Tampilan HP / Layar Kecil: Bottom Navigation Bar
    return Scaffold(
      backgroundColor: _bgLight,
      body: _halaman(_currentIndex),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: _surfaceWhite,
          border: const Border(top: BorderSide(color: _borderSoft)),
          boxShadow: [
            BoxShadow(
              color: _emeraldDark.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            child: Row(
              children: [
                _buildBottomNavItem(
                  index: 0,
                  iconOutlined: Icons.medication_outlined,
                  iconFilled: Icons.medication_rounded,
                  label: 'Obat',
                ),
                _buildBottomNavItem(
                  index: 1,
                  iconOutlined: Icons.point_of_sale_outlined,
                  iconFilled: Icons.point_of_sale_rounded,
                  label: 'Kasir',
                ),
                _buildBottomNavItem(
                  index: 2,
                  iconOutlined: Icons.receipt_long_outlined,
                  iconFilled: Icons.receipt_long_rounded,
                  label: 'Riwayat',
                ),
                _buildBottomNavItem(
                  index: 3,
                  iconOutlined: Icons.local_pharmacy_outlined,
                  iconFilled: Icons.local_pharmacy_rounded,
                  label: 'Apotek',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
