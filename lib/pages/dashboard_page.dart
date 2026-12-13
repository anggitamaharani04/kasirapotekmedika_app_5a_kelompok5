import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/produk_image_helper.dart';
import '../models/produk.dart';
import 'form_produk_page.dart';

// Halaman Beranda: katalog obat, peringatan kedaluwarsa & stok menipis
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const _bgLight = Color(0xFFF8FAFC);
  static const _surfaceWhite = Color(0xFFFFFFFF);
  static const _emeraldDark = Color(0xFF064E3B);
  static const _tealAccent = Color(0xFF0D9488);
  static const _mintSoft = Color(0xFFCCFBF1);
  static const _borderSoft = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF64748B);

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
        backgroundColor: _surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFBE123C),
              size: 28,
            ),
            SizedBox(width: 10),
            Text('Hapus Obat?', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Yakin ingin menghapus "${item.nama}" dari database? Data yang dihapus tidak dapat dipulihkan.',
          style: const TextStyle(height: 1.4, color: _textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: _textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFBE123C),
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
                  backgroundColor: _emeraldDark,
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
        const Color(0xFFFEF3C7),
        const Color(0xFFB45309),
        icon: Icons.warning_amber_rounded,
      );
    }
    return _badge('Stok ${p.stok}', _mintSoft, _emeraldDark);
  }

  Widget _badgeExp(Produk p) {
    if (p.isKedaluwarsa) {
      return _badge('KEDALUWARSA', const Color(0xFFBE123C), Colors.white);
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
      const Color(0xFFF1F5F9),
      _textMuted,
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
        gradasi = [_tealAccent, _emeraldDark];
        ikon = Icons.medication_rounded;
        warnaLingkaranGolongan = const Color(0xFF16A34A);
        break;
      case 'Bebas Terbatas':
        gradasi = [const Color(0xFF0F766E), const Color(0xFF134E4A)];
        ikon = Icons.liquor_rounded;
        warnaLingkaranGolongan = const Color(0xFF0284C7);
        break;
      case 'Obat Keras':
        gradasi = [const Color(0xFF9F1239), const Color(0xFF4C0519)];
        ikon = Icons.vaccines_rounded;
        warnaLingkaranGolongan = const Color(0xFFDC2626);
        hurufGolongan = 'K';
        break;
      case 'Suplemen':
        gradasi = [const Color(0xFF115E59), _emeraldDark];
        ikon = Icons.bolt_rounded;
        warnaLingkaranGolongan = const Color(0xFFD97706);
        break;
      default:
        gradasi = [_emeraldDark, const Color(0xFF022C22)];
        ikon = Icons.medical_services_rounded;
        warnaLingkaranGolongan = _tealAccent;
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
              backgroundColor: _mintSoft.withValues(alpha: 0.14),
            ),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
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
        color: _surfaceWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isKedaluwarsa ? const Color(0xFFBE123C) : _borderSoft,
          width: item.isKedaluwarsa ? 1.5 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _emeraldDark.withValues(alpha: 0.04),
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
                  child: _badge(
                    'Rx RESEP',
                    const Color(0xFFBE123C),
                    Colors.white,
                  ),
                ),
              if (item.diskonPersen > 0)
                Positioned(
                  top: 8,
                  left: 8,
                  child: _badge(
                    '-${item.diskonPersen}%',
                    _tealAccent,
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
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.namaGenerik.isEmpty ? item.kategori : item.namaGenerik,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: _textMuted),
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
                      child: Text(
                        _currency.format(hargaFinal),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _emeraldDark,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      ' /${item.satuan}',
                      style: const TextStyle(fontSize: 10.5, color: _textMuted),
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
              color: _bgLight,
              border: Border(top: BorderSide(color: _borderSoft)),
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
                        color: _mintSoft.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: _emeraldDark,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _emeraldDark,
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
                      color: const Color(0xFFFFE4E6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: Color(0xFFBE123C),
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
            color: isAktif ? _mintSoft.withValues(alpha: 0.55) : _surfaceWhite,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: isAktif ? warna : _borderSoft,
              width: isAktif ? 1.6 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: _emeraldDark.withValues(alpha: 0.04),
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
                  color: warna.withValues(alpha: 0.12),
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
                        color: _textMuted,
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
      backgroundColor: _bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _surfaceWhite,
        surfaceTintColor: _surfaceWhite,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _mintSoft,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: _tealAccent.withValues(alpha: 0.35)),
              ),
              child: const Icon(
                Icons.local_pharmacy_rounded,
                color: _emeraldDark,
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
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: _textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  _tanggalHariIni(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _tealAccent,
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
              color: _bgLight,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: _borderSoft),
            ),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded, color: _emeraldDark),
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
          // 1. Banner omzet hari ini (Emerald Gelap & Teal)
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
                    colors: [_emeraldDark, _tealAccent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: _emeraldDark.withValues(alpha: 0.16),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -20,
                      top: -24,
                      child: CircleAvatar(
                        radius: 54,
                        backgroundColor: _mintSoft.withValues(alpha: 0.14),
                      ),
                    ),
                    Positioned(
                      right: 52,
                      bottom: -36,
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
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
                                    Icons.payments_rounded,
                                    color: _mintSoft,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Total Penjualan Hari Ini',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.88,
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
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.receipt_long_rounded,
                                  color: _mintSoft,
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
                      warna: const Color(0xFFBE123C),
                    ),
                    const SizedBox(width: 8),
                    _kartuPeringatan(
                      kodeFilter: 'hampir',
                      label: 'Exp < 90 hr',
                      jumlah: hampir,
                      icon: Icons.event_busy_rounded,
                      warna: const Color(0xFFB45309),
                    ),
                    const SizedBox(width: 8),
                    _kartuPeringatan(
                      kodeFilter: 'menipis',
                      label: 'Stok menipis',
                      jumlah: menipis,
                      icon: Icons.inventory_2_rounded,
                      warna: _tealAccent,
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          // 3. Kotak pencarian
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: _surfaceWhite,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: _borderSoft),
                boxShadow: [
                  BoxShadow(
                    color: _emeraldDark.withValues(alpha: 0.04),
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
                  hintStyle: const TextStyle(fontSize: 13.5, color: _textMuted),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: _tealAccent,
                  ),
                  suffixIcon: _keywordPencarian.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: _emeraldDark,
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
                        color: isSelected ? _emeraldDark : _surfaceWhite,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? _emeraldDark : _borderSoft,
                        ),
                      ),
                      child: Text(
                        _kategoriList[index],
                        style: TextStyle(
                          color: isSelected ? Colors.white : _textMuted,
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
                    child: CircularProgressIndicator(color: _tealAccent),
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
                            color: Color(0xFFBE123C),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Gagal Memuat Database Lokal',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: _textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Pastikan aplikasi dijalankan di Windows Desktop atau Emulator Android (bukan Web/Chrome).\n\nDetail: ${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _textMuted,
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
                            color: _mintSoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.medication_liquid_rounded,
                            size: 46,
                            color: _emeraldDark,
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
                            color: _emeraldDark,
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final refresh = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FormProdukPage()),
          );
          if (refresh == true) _muatData();
        },
        backgroundColor: _emeraldDark,
        elevation: 3,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Obat',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
