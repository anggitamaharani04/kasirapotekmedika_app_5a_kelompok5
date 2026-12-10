import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/database_helper.dart';
import 'main_navigation_page.dart';

class SplashScreenPage extends StatefulWidget {
  const SplashScreenPage({super.key});

  @override
  State<SplashScreenPage> createState() => _SplashScreenPageState();
}

class _SplashScreenPageState extends State<SplashScreenPage>
    with SingleTickerProviderStateMixin {
  static const _sunsetNight = Color(0xFF0F0C29);
  static const _sunsetPurple = Color(0xFF302B63);
  static const _sunsetPink = Color(0xFFFF2A85);
  static const _sunsetOrange = Color(0xFFFF7B54);
  static const _sunsetCyan = Color(0xFF22D3EE);
  static const _sunsetGold = Color(0xFFFDE047);

  static const int _totalDetik = 10;
  int _sisaDetik = _totalDetik;
  double _progress = 0.0;
  String _namaApotek = 'KASIR APOTEK MEDIKA';
  bool _sudahNavigasi = false;

  Timer? _countdownTimer;
  Timer? _smoothProgressTimer;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  final List<String> _tahapPemuatan = const [
    'Menyiapkan database & katalog obat premium...',
    'Memverifikasi stok & tanggal kedaluwarsa...',
    'Menyelaraskan modul kasir POS & struk 58mm...',
    'Sistem Apotek Medika siap melayani pasien...',
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _inisialisasiSistem();
    _mulaiTimer10Detik();
  }

  Future<void> _inisialisasiSistem() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final namaTersimpan = prefs.getString('nama_toko');
      if (namaTersimpan != null && namaTersimpan.trim().isNotEmpty && mounted) {
        final upper = namaTersimpan.trim().toUpperCase();
        setState(() {
          _namaApotek = upper.startsWith('KASIR') ? upper : 'KASIR $upper';
        });
      }
      await DatabaseHelper.instance.database;
    } catch (_) {
      // Tetap lanjutkan timer agar layar pembuka tidak terhenti
    }
  }

  void _mulaiTimer10Detik() {
    const intervalMs = 50;
    int elapsedMs = 0;
    const totalMs = _totalDetik * 1000;

    _smoothProgressTimer = Timer.periodic(
      const Duration(milliseconds: intervalMs),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        elapsedMs += intervalMs;
        final ratio = (elapsedMs / totalMs).clamp(0.0, 1.0);
        setState(() => _progress = ratio);

        if (elapsedMs >= totalMs) {
          timer.cancel();
          _masukKeAplikasi();
        }
      },
    );

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_sisaDetik > 1) {
        setState(() => _sisaDetik--);
      } else {
        setState(() => _sisaDetik = 0);
        timer.cancel();
      }
    });
  }

  void _masukKeAplikasi() {
    if (_sudahNavigasi || !mounted) return;
    _sudahNavigasi = true;
    _countdownTimer?.cancel();
    _smoothProgressTimer?.cancel();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (_, _, _) => const MainNavigationPage(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _smoothProgressTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  String get _pesanStatusSaatIni {
    final idx = (_progress * _tahapPemuatan.length).floor().clamp(
      0,
      _tahapPemuatan.length - 1,
    );
    return _tahapPemuatan[idx];
  }

  @override
  Widget build(BuildContext context) {
    final lebarLayar = MediaQuery.of(context).size.width;
    final isDesktop = lebarLayar >= 720;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _sunsetNight,
              _sunsetPurple,
              Color(0xFF6B21A8),
              Color(0xFFBE185D),
              _sunsetOrange,
            ],
            stops: [0.0, 0.32, 0.62, 0.85, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            // Ornamen Matahari Senja di kanan atas
            Positioned(
              right: isDesktop ? 80 : -45,
              top: isDesktop ? 40 : -35,
              child: Container(
                width: isDesktop ? 260 : 200,
                height: isDesktop ? 260 : 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      _sunsetGold.withValues(alpha: 0.42),
                      _sunsetPink.withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Pendar cahaya Neon Cyan di kiri bawah
            Positioned(
              left: isDesktop ? 70 : -60,
              bottom: isDesktop ? 40 : -50,
              child: Container(
                width: isDesktop ? 280 : 210,
                height: isDesktop ? 280 : 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _sunsetCyan.withValues(alpha: 0.25),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // Kartu Utama Glassmorphism di Tengah
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 34,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF141033).withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 32,
                            offset: const Offset(0, 14),
                          ),
                          BoxShadow(
                            color: _sunsetPink.withValues(alpha: 0.22),
                            blurRadius: 28,
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Badge Premium
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _sunsetGold.withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  color: _sunsetGold,
                                  size: 14,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'PREMIUM PHARMACY & POS',
                                  style: TextStyle(
                                    color: _sunsetGold,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 26),

                          // Logo Apotek dengan Animasi Denyut
                          ScaleTransition(
                            scale: _pulseAnimation,
                            child: Container(
                              width: 104,
                              height: 104,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [
                                    _sunsetPink,
                                    _sunsetOrange,
                                    _sunsetGold,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _sunsetPink.withValues(alpha: 0.55),
                                    blurRadius: 26,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.all(4),
                              child: Container(
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _sunsetNight,
                                ),
                                child: const Icon(
                                  Icons.local_pharmacy_rounded,
                                  size: 48,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Nama Apotek & Deskripsi
                          Text(
                            _namaApotek,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Sistem Kasir Modern, Manajemen Stok & Layanan Pasien',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withValues(alpha: 0.78),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Box Timer Hitung Mundur 10 Detik
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.timer_outlined,
                                          color: _sunsetCyan,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Membuka Aplikasi',
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.85,
                                            ),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [_sunsetPink, _sunsetOrange],
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$_sisaDetik detik',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                // Progress Bar Gradien Sunset
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Stack(
                                    children: [
                                      Container(
                                        height: 8,
                                        width: double.infinity,
                                        color: Colors.white.withValues(
                                          alpha: 0.14,
                                        ),
                                      ),
                                      FractionallySizedBox(
                                        widthFactor: _progress,
                                        child: Container(
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                _sunsetCyan,
                                                _sunsetPink,
                                                _sunsetGold,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // Pesan Status Dinamis
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 300),
                                  child: Text(
                                    _pesanStatusSaatIni,
                                    key: ValueKey(_pesanStatusSaatIni),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: _sunsetCyan,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Baris Bawah: Versi & Tombol Masuk Sekarang
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Versi 1.0.0',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                ),
                                onPressed: _masukKeAplikasi,
                                icon: const Text(
                                  'Masuk Sekarang',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                label: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
