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
  static const _vicePink = Color(0xFFFF2A85);
  static const _viceOrange = Color(0xFFFF7B54);
  static const _vicePurple = Color(0xFF4C1D95);
  static const _viceNight = Color(0xFF1E1B4B);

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
            gradient: isSelected
                ? const LinearGradient(colors: [_vicePink, _viceOrange])
                : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? iconFilled : iconOutlined,
                size: 22,
                color: isSelected ? Colors.white : const Color(0xFF7E699A),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? Colors.white : const Color(0xFF7E699A),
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
        backgroundColor: const Color(0xFFFDF8FF),
        body: Row(
          children: [
            Container(
              width: lebarLayar >= 1100 ? 220 : 88,
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(
                  right: BorderSide(color: Color(0xFFF3E8FF), width: 1.5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _vicePurple.withValues(alpha: 0.06),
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
                              gradient: const LinearGradient(
                                colors: [_vicePink, _viceOrange],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.local_pharmacy_rounded,
                              color: Colors.white,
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
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                      color: _viceNight,
                                    ),
                                  ),
                                  Text(
                                    'POS & Inventori',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF8B5CF6),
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
                        indicatorColor: _vicePink.withValues(alpha: 0.14),
                        selectedIconTheme: const IconThemeData(
                          color: _vicePink,
                          size: 24,
                        ),
                        unselectedIconTheme: const IconThemeData(
                          color: Color(0xFF7E699A),
                          size: 22,
                        ),
                        selectedLabelTextStyle: const TextStyle(
                          color: _vicePink,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                        unselectedLabelTextStyle: const TextStyle(
                          color: Color(0xFF5B4B75),
                          fontWeight: FontWeight.w600,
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
      backgroundColor: const Color(0xFFFDF8FF),
      body: _halaman(_currentIndex),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: Color(0xFFF3E8FF))),
          boxShadow: [
            BoxShadow(
              color: _vicePurple.withValues(alpha: 0.08),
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
