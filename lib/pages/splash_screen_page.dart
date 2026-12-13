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
  static const _bgLight = Color(0xFFF8FAFC);
  static const _surfaceWhite = Color(0xFFFFFFFF);
  static const _emeraldDark = Color(0xFF064E3B);
  static const _tealAccent = Color(0xFF0D9488);
  static const _mintSoft = Color(0xFFCCFBF1);
  static const _borderSoft = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF475569);

  static const int _totalDetik = 10;
  int _sisaDetik = _totalDetik;
  double _progress = 0.0;
  String _namaApotek = 'KASIR APOTEK MEDIKA';
  bool _sudahNavigasi = false;

  Timer? _countdownTimer;
  Timer? _smoothProgressTimer;
  late final AnimationController _entranceController;
  late final Animation<double> _fadeEntrance;
  late final Animation<double> _scaleLogo;
  late final Animation<Offset> _slideContent;

  final List<String> _tahapPemuatan = const [
    'Menyiapkan database & katalog obat...',
    'Memverifikasi stok & tanggal kedaluwarsa...',
    'Menyelaraskan modul kasir POS & struk 58mm...',
    'Sistem apotek siap melayani pasien...',
  ];

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _fadeEntrance = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );

    _scaleLogo = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
      ),
    );

    _slideContent =
        Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: const Interval(0.15, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    _entranceController.forward();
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
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => const MainNavigationPage(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _smoothProgressTimer?.cancel();
    _entranceController.dispose();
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
      backgroundColor: _bgLight,
      body: Stack(
        children: [
          // Aksen lembut mint di pojok kanan atas
          Positioned(
            right: isDesktop ? 90 : -55,
            top: isDesktop ? 48 : -45,
            child: Container(
              width: isDesktop ? 240 : 180,
              height: isDesktop ? 240 : 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _mintSoft.withValues(alpha: 0.55),
              ),
            ),
          ),

          // Aksen lembut teal muda di pojok kiri bawah
          Positioned(
            left: isDesktop ? 80 : -65,
            bottom: isDesktop ? 48 : -55,
            child: Container(
              width: isDesktop ? 250 : 190,
              height: isDesktop ? 250 : 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _tealAccent.withValues(alpha: 0.08),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: FadeTransition(
                    opacity: _fadeEntrance,
                    child: SlideTransition(
                      position: _slideContent,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 34,
                        ),
                        decoration: BoxDecoration(
                          color: _surfaceWhite,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: _borderSoft),
                          boxShadow: [
                            BoxShadow(
                              color: _emeraldDark.withValues(alpha: 0.06),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Badge Klinis Bersih
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _mintSoft,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_user_rounded,
                                    color: _emeraldDark,
                                    size: 14,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'PHARMACY POINT OF SALE',
                                    style: TextStyle(
                                      color: _emeraldDark,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Logo Unik Apotek Medika (Huruf M + Palang Medis)
                            ScaleTransition(
                              scale: _scaleLogo,
                              child: Column(
                                children: [
                                  Container(
                                    width: 92,
                                    height: 92,
                                    decoration: BoxDecoration(
                                      color: _mintSoft.withValues(alpha: 0.65),
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: _tealAccent.withValues(
                                          alpha: 0.35,
                                        ),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: const Center(
                                      child: _MedikaLogoMark(
                                        size: 48,
                                        primaryColor: _emeraldDark,
                                        accentColor: _tealAccent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Container(
                                    width: 34,
                                    height: 3,
                                    decoration: BoxDecoration(
                                      color: _tealAccent,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Nama Apotek & Deskripsi
                            Text(
                              _namaApotek,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: _textPrimary,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Sistem Kasir, Manajemen Stok & Layanan Pasien',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: _textMuted,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 26),

                            // Box Progress & Timer
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _bgLight,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: _borderSoft),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.schedule_rounded,
                                            color: _tealAccent,
                                            size: 17,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Menyiapkan Aplikasi',
                                            style: TextStyle(
                                              color: _textPrimary,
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
                                          color: _mintSoft,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          '$_sisaDetik detik',
                                          style: const TextStyle(
                                            color: _emeraldDark,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  // Progress Bar Teal di atas track Mint
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: _progress,
                                      minHeight: 7,
                                      backgroundColor: _mintSoft,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            _tealAccent,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Pesan Status Dinamis
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 280),
                                    child: Text(
                                      _pesanStatusSaatIni,
                                      key: ValueKey(_pesanStatusSaatIni),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: _emeraldDark,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Baris Bawah: Versi & Tombol Masuk Sekarang
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Versi 1.0.0',
                                  style: TextStyle(
                                    color: _textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: _emeraldDark,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                  ),
                                  onPressed: _masukKeAplikasi,
                                  icon: const Text(
                                    'Masuk Sekarang',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  label: const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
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
            ),
          ),
        ],
      ),
    );
  }
}

class _MedikaLogoMark extends StatelessWidget {
  final double size;
  final Color primaryColor;
  final Color accentColor;

  const _MedikaLogoMark({
    required this.size,
    required this.primaryColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MedikaLogoPainter(
        primaryColor: primaryColor,
        accentColor: accentColor,
      ),
    );
  }
}

class _MedikaLogoPainter extends CustomPainter {
  final Color primaryColor;
  final Color accentColor;

  _MedikaLogoPainter({required this.primaryColor, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final mainPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.115
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final mPath = Path()
      ..moveTo(w * 0.15, h * 0.84)
      ..lineTo(w * 0.15, h * 0.22)
      ..lineTo(w * 0.50, h * 0.54)
      ..lineTo(w * 0.85, h * 0.22)
      ..lineTo(w * 0.85, h * 0.84);

    canvas.drawPath(mPath, mainPaint);

    final crossPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round;

    final cx = w * 0.50;
    final cy = h * 0.74;
    final arm = w * 0.08;

    canvas.drawLine(Offset(cx - arm, cy), Offset(cx + arm, cy), crossPaint);
    canvas.drawLine(Offset(cx, cy - arm), Offset(cx, cy + arm), crossPaint);
  }

  @override
  bool shouldRepaint(covariant _MedikaLogoPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor;
  }
}
