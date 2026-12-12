import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/produk_image_helper.dart';
import '../models/produk.dart';
import 'form_produk_page.dart';

// Halaman Beranda: katalog obat, peringatan kedaluwarsa & stok menipis
// Tema: Vice City Sunset (GTA VI Inspired Palette)
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  // Palet Warna GTA VI (Vice City Sunset)
  static const _vicePink = Color(0xFFFF2A85);
  static const _viceOrange = Color(0xFFFF7B54);
  static const _vicePurple = Color(0xFF4C1D95);
  static const _viceNight = Color(0xFF1E1B4B);
  static const _viceCyan = Color(0xFF06B6D4);
  static const _warnaLatar = Color(0xFFFDF8FF); // Soft pastel lavender-white

  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  int _kategoriTerpilih = 0;
  String? _filterPeringatan; // 'exp', 'hampir', 'menipis', atau null

  final List<String> _kategoriList = [
    'Semua',
    'Obat Bebas',
    'Bebas Terbatas',
    'Obat Keras',
    'Suplemen',
    'Alkes',
  ];

  late Future<List<Produk>> _produkFuture;
  late Future<List<Produk>> _semuaProdukFuture;
  late Future<JsonMap> _omzetFuture;

  final _searchController = TextEditingController();
  String _keywordPencarian = '';

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _muatData() {
    setState(() {
      if (_keywordPencarian.trim().isNotEmpty) {
        _produkFuture = DatabaseHelper.instance.searchProduk(
          _keywordPencarian.trim(),
        );
      } else {
        _produkFuture = DatabaseHelper.instance.getProdukByKategori(
          _kategoriList[_kategoriTerpilih],
        );
      }
      _semuaProdukFuture = DatabaseHelper.instance.getAllProduk();
      _omzetFuture = DatabaseHelper.instance.getRingkasanOmzetHariIni();
    });
  }

  String _formatExp(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '-';
    return DateFormat('MM/yy').format(dt);
  }

  String _tanggalHariIni() {
    final now = DateTime.now();
    const hari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${hari[now.weekday - 1]}, ${now.day} ${bulan[now.month - 1]} ${now.year}';
  }

  void _konfirmasiHapusProduk(Produk item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: _vicePink, size: 28),
            SizedBox(width: 10),
            Text('Hapus Obat?', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Yakin ingin menghapus "${item.nama}" dari database? Data yang dihapus tidak dapat dipulihkan.',
          style: const TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _vicePink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await DatabaseHelper.instance.deleteProduk(item.id!);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('"${item.nama}" berhasil dihapus.'),
                  backgroundColor: _viceNight,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
              _muatData();
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _badge(String label, Color bg, Color fg, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeStok(Produk p) {
    if (p.stok == 0) {
      return _badge(
        'Habis',
        const Color(0xFFFFE4E6),
        const Color(0xFFBE123C),
        icon: Icons.error_outline,
      );
    }
    if (p.stokMenipis) {
      return _badge(
        'Sisa ${p.stok}',
        const Color(0xFFFFEDD5),
        const Color(0xFFC2410C),
        icon: Icons.warning_amber_rounded,
      );
    }
    return _badge(
      'Stok ${p.stok}',
      const Color(0xFFCFFAFE),
      const Color(0xFF0E7490),
    );
  }

  Widget _badgeExp(Produk p) {
    if (p.isKedaluwarsa) {
      return _badge('KEDALUWARSA', _vicePink, Colors.white);
    }
    if (p.hampirKedaluwarsa) {
      return _badge(
        'Exp ${_formatExp(p.tanggalKedaluwarsa)}',
        const Color(0xFFFEF3C7),
        const Color(0xFFB45309),
      );
    }
    return _badge(
      'Exp ${_formatExp(p.tanggalKedaluwarsa)}',
      const Color(0xFFF3E8FF),
      _vicePurple,
    );
  }

  Widget _buildSmartProductImage(Produk item) {
    final fallbackPlaceholder = _buildCategoryGradientPlaceholder(item);
    final resolvedPath = ProdukImageHelper.resolvePath(
      gambarUrl: item.gambarUrl,
      kodeProduk: item.kodeProduk,
      namaProduk: item.nama,
    );
    if (resolvedPath.isNotEmpty) {
      return SizedBox(
        height: 100,
        width: double.infinity,
        child: ProdukImageHelper.buildImage(
          gambarUrl: item.gambarUrl,
          kodeProduk: item.kodeProduk,
          namaProduk: item.nama,
          fallbackWidget: fallbackPlaceholder,
        ),
      );
    }
    return fallbackPlaceholder;
  }

  Widget _buildCategoryGradientPlaceholder(Produk item) {

    List<Color> gradasi;
    IconData ikon;
    Color warnaLingkaranGolongan;
    String? hurufGolongan;

    switch (item.kategori) {
      case 'Obat Bebas':
        gradasi = [const Color(0xFF06B6D4), const Color(0xFF0E7490)];
        ikon = Icons.medication_rounded;
        warnaLingkaranGolongan = const Color(0xFF22C55E);
        break;
      case 'Bebas Terbatas':
        gradasi = [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)];
        ikon = Icons.liquor_rounded;
        warnaLingkaranGolongan = const Color(0xFF3B82F6);
        break;
      case 'Obat Keras':
        gradasi = [_vicePink, const Color(0xFF9D174D)];
        ikon = Icons.vaccines_rounded;
        warnaLingkaranGolongan = const Color(0xFFEF4444);
        hurufGolongan = 'K';
        break;
      case 'Suplemen':
        gradasi = [_viceOrange, const Color(0xFFD97706)];
        ikon = Icons.bolt_rounded;
        warnaLingkaranGolongan = const Color(0xFFF59E0B);
        break;
      default:
        gradasi = [_vicePurple, _viceNight];
        ikon = Icons.medical_services_rounded;
        warnaLingkaranGolongan = _viceCyan;
    }

    return Container(
      height: 100,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradasi,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            bottom: -15,
            child: CircleAvatar(
              radius: 36,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, size: 32, color: Colors.white),
            ),
          ),
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: warnaLingkaranGolongan,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: hurufGolongan != null
                  ? Text(
                      hurufGolongan,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Produk item) {
    final hargaFinal = item.hargaJual * (1 - item.diskonPersen / 100);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isKedaluwarsa ? _vicePink : const Color(0xFFF3E8FF),
          width: item.isKedaluwarsa ? 1.5 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _vicePurple.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Gambar produk + badge mengambang
          Stack(
            children: [
              _buildSmartProductImage(item),
              if (item.perluResep)
                Positioned(
                  top: 8,
                  right: 8,
                  child: _badge('Rx RESEP', _vicePink, Colors.white),
                ),
              if (item.diskonPersen > 0)
                Positioned(
                  top: 8,
                  left: 8,
                  child: _badge(
                    '-${item.diskonPersen}%',
                    _viceOrange,
                    Colors.white,
                  ),
                ),
            ],
          ),

          // Detail informasi obat
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: _viceNight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.namaGenerik.isEmpty ? item.kategori : item.namaGenerik,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF7E699A),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [_badgeStok(item), _badgeExp(item)],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [_vicePink, _vicePurple],
                        ).createShader(bounds),
                        child: Text(
                          _currency.format(hargaFinal),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      ' /${item.satuan}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Spacer(),

          // Bar aksi bawah (Edit & Hapus)
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFFFAF5FF),
              border: Border(top: BorderSide(color: Color(0xFFF3E8FF))),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () async {
                      final refresh = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FormProdukPage(produk: item),
                        ),
                      );
                      if (refresh == true) _muatData();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _vicePurple.withValues(alpha: 0.1),
                            _vicePink.withValues(alpha: 0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: _vicePurple,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _vicePurple,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _konfirmasiHapusProduk(item),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _vicePink.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: _vicePink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuPeringatan({
    required String kodeFilter,
    required String label,
    required int jumlah,
    required IconData icon,
    required Color warna,
  }) {
    final isAktif = _filterPeringatan == kodeFilter;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _filterPeringatan = isAktif ? null : kodeFilter;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isAktif ? warna.withValues(alpha: 0.12) : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: isAktif ? warna : const Color(0xFFF3E8FF),
              width: isAktif ? 1.6 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: _vicePurple.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: warna),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$jumlah',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: warna,
                      ),
                    ),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF5B4B75),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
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
    final jumlahKolom = lebarLayar >= 900
        ? 4
        : lebarLayar >= 600
        ? 3
        : 2;

    return Scaffold(
      backgroundColor: _warnaLatar,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_vicePink, _viceOrange],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(11),
                boxShadow: [
                  BoxShadow(
                    color: _vicePink.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.local_pharmacy_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kasir Apotek',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: _viceNight,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  _tanggalHariIni(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF8B5CF6),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E8FF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded, color: _vicePurple),
              tooltip: 'Segarkan Data',
              onPressed: () {
                setState(() => _filterPeringatan = null);
                _muatData();
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Banner omzet hari ini ala Vice City Sunset (GTA VI)
          FutureBuilder<JsonMap>(
            future: _omzetFuture,
            builder: (context, snapshot) {
              final omzet = snapshot.data?['total_omzet'] ?? 0.0;
              final totalTrx = snapshot.data?['total_transaksi'] ?? 0;

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      _viceNight, // Deep midnight purple
                      _vicePurple, // Twilight violet
                      _vicePink, // Neon Vice City magenta
                      _viceOrange, // Leonida sunset coral
                    ],
                    stops: [0.0, 0.35, 0.72, 1.0],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: _vicePink.withValues(alpha: 0.32),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Ornamen matahari sunset GTA VI
                    Positioned(
                      right: -18,
                      top: -22,
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFFFDE047).withValues(alpha: 0.32),
                              _vicePink.withValues(alpha: 0.05),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 45,
                      bottom: -35,
                      child: CircleAvatar(
                        radius: 42,
                        backgroundColor: _viceCyan.withValues(alpha: 0.14),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.auto_awesome_rounded,
                                    color: Color(0xFFFDE047),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Total Penjualan Hari Ini',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _currency.format(omzet),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _viceNight.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.receipt_long_rounded,
                                  color: Color(0xFF67E8F9),
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$totalTrx Trx',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // 2. Ringkasan peringatan obat (bisa diketuk untuk memfilter)
          FutureBuilder<List<Produk>>(
            future: _semuaProdukFuture,
            builder: (context, snapshot) {
              final semua = snapshot.data ?? [];
              final exp = semua.where((p) => p.isKedaluwarsa).length;
              final hampir = semua.where((p) => p.hampirKedaluwarsa).length;
              final menipis = semua
                  .where((p) => p.stok == 0 || p.stokMenipis)
                  .length;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _kartuPeringatan(
                      kodeFilter: 'exp',
                      label: 'Kedaluwarsa',
                      jumlah: exp,
                      icon: Icons.dangerous_rounded,
                      warna: _vicePink,
                    ),
                    const SizedBox(width: 8),
                    _kartuPeringatan(
                      kodeFilter: 'hampir',
                      label: 'Exp < 90 hr',
                      jumlah: hampir,
                      icon: Icons.event_busy_rounded,
                      warna: _viceOrange,
                    ),
                    const SizedBox(width: 8),
                    _kartuPeringatan(
                      kodeFilter: 'menipis',
                      label: 'Stok menipis',
                      jumlah: menipis,
                      icon: Icons.inventory_2_rounded,
                      warna: _viceCyan,
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          // 3. Kotak pencarian modern
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFF3E8FF)),
                boxShadow: [
                  BoxShadow(
                    color: _vicePurple.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  _keywordPencarian = val;
                  _filterPeringatan = null;
                  _muatData();
                },
                decoration: InputDecoration(
                  hintText: 'Cari nama obat, generik, atau kode...',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFFA78BFA),
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: _vicePink,
                  ),
                  suffixIcon: _keywordPencarian.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: _vicePurple,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            _keywordPencarian = '';
                            _muatData();
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 4. Filter golongan obat
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _kategoriList.length,
              itemBuilder: (context, index) {
                final isSelected =
                    _kategoriTerpilih == index && _filterPeringatan == null;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      _kategoriTerpilih = index;
                      _filterPeringatan = null;
                      _searchController.clear();
                      _keywordPencarian = '';
                      _muatData();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? const LinearGradient(
                                colors: [_vicePurple, _vicePink],
                              )
                            : null,
                        color: isSelected ? null : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? Colors.transparent
                              : const Color(0xFFE9D5FF),
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: _vicePink.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        _kategoriList[index],
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF5B4B75),
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // 5. Katalog obat
          Expanded(
            child: FutureBuilder<List<Produk>>(
              future: _filterPeringatan != null
                  ? _semuaProdukFuture
                  : _produkFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: _vicePink),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.storage_rounded,
                            size: 48,
                            color: _vicePink,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Gagal Memuat Database Lokal',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: _viceNight,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Pastikan aplikasi dijalankan di Windows Desktop atau Emulator Android (bukan Web/Chrome).\n\nDetail: ${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                var daftar = snapshot.data ?? [];

                // Filter tambahan jika kartu peringatan sedang dipilih
                if (_filterPeringatan == 'exp') {
                  daftar = daftar.where((p) => p.isKedaluwarsa).toList();
                } else if (_filterPeringatan == 'hampir') {
                  daftar = daftar.where((p) => p.hampirKedaluwarsa).toList();
                } else if (_filterPeringatan == 'menipis') {
                  daftar = daftar
                      .where((p) => p.stok == 0 || p.stokMenipis)
                      .toList();
                }

                if (daftar.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3E8FF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.medication_liquid_rounded,
                            size: 46,
                            color: _vicePink,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _keywordPencarian.isNotEmpty
                              ? 'Obat "$_keywordPencarian" tidak ditemukan.'
                              : _filterPeringatan != null
                              ? 'Tidak ada obat pada status peringatan ini.'
                              : 'Belum ada obat pada golongan ini.',
                          style: const TextStyle(
                            color: Color(0xFF6B21A8),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: jumlahKolom,
                    mainAxisExtent: 268,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: daftar.length,
                  itemBuilder: (context, index) =>
                      _buildProductCard(daftar[index]),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_vicePink, _viceOrange]),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: _vicePink.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () async {
            final refresh = await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const FormProdukPage()),
            );
            if (refresh == true) _muatData();
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            'Tambah Obat',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}
