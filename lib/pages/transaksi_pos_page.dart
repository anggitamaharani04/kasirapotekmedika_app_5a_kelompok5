// Layar Transaksi Kasir Apotek & Keranjang Belanja
// Tema: Vice City Sunset (GTA VI Inspired Palette) - Responsif HP, Tablet & Laptop
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/database_helper.dart';
import '../helpers/produk_image_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/cart_item.dart';
import '../models/karyawan.dart';
import '../models/pelanggan.dart';
import '../models/produk.dart';
import '../models/transaksi.dart';

class TransaksiPosPage extends StatefulWidget {
  const TransaksiPosPage({super.key});

  @override
  State<TransaksiPosPage> createState() => _TransaksiPosPageState();
}

class _TransaksiPosPageState extends State<TransaksiPosPage> {
  static const _vicePink = Color(0xFFFF2A85);
  static const _viceOrange = Color(0xFFFF7B54);
  static const _vicePurple = Color(0xFF4C1D95);
  static const _viceNight = Color(0xFF1E1B4B);
  static const _warnaLatar = Color(0xFFFDF8FF);

  static const _presetCatatan = [
    '3x1 sesudah makan',
    '2x1 sesudah makan',
    '1x1 sesudah makan',
    '1x1 sebelum tidur',
    'Bila perlu / demam',
    'Sesuai resep dokter',
  ];

  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // Sesi kasir & pasien (tanpa default, pilih langsung lewat dropdown)
  int? _activeCashierId;
  String? _activeCashierName;
  List<Karyawan> _daftarKaryawan = [];
  List<Pelanggan> _daftarPelanggan = [];
  Pelanggan? _pelangganTerpilih;

  // Catatan aturan pakai / resep per id produk di keranjang
  final Map<int, String> _catatanItem = {};

  // Filter golongan & pencarian
  int _kategoriTerpilih = 0;
  final List<String> _kategoriList = [
    'Semua',
    'Obat Bebas',
    'Bebas Terbatas',
    'Obat Keras',
    'Suplemen',
    'Alkes',
  ];
  final _searchController = TextEditingController();
  String _keywordPencarian = '';

  late Future<List<Produk>> _produkFuture;

  // Keranjang belanja (key = id produk)
  final Map<int, CartItem> _cart = {};

  int get _totalItemCart =>
      _cart.values.fold(0, (sum, item) => sum + item.kuantiti);
  double get _totalBelanjaCart =>
      _cart.values.fold(0.0, (sum, item) => sum + item.subtotal);

  @override
  void initState() {
    super.initState();
    _muatSesiKasirDanPelanggan();
    _muatKatalogProduk();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _muatSesiKasirDanPelanggan() async {
    final prefs = await SharedPreferences.getInstance();
    final karyawanList = await DatabaseHelper.instance.getAllKaryawan();
    final pelangganList = await DatabaseHelper.instance.getAllPelanggan();
    if (!mounted) return;
    setState(() {
      _daftarKaryawan = karyawanList;
      _daftarPelanggan = pelangganList;

      final savedId =
          prefs.getInt('id_kasir_aktif') ?? prefs.getInt('active_cashier_id');
      if (savedId != null && karyawanList.any((k) => k.id == savedId)) {
        final aktif = karyawanList.firstWhere((k) => k.id == savedId);
        _activeCashierId = aktif.id;
        _activeCashierName = aktif.namaKaryawan;
      } else {
        _activeCashierId = null;
        _activeCashierName = null;
      }
    });
  }

  void _muatKatalogProduk() {
    setState(() {
      if (_keywordPencarian.isNotEmpty) {
        _produkFuture = DatabaseHelper.instance.searchProduk(_keywordPencarian);
      } else {
        _produkFuture = DatabaseHelper.instance.getProdukByKategori(
          _kategoriList[_kategoriTerpilih],
        );
      }
    });
  }

  void _snack(String pesan, Color warna) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          pesan,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: warna,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Color _warnaKategori(String kategori) {
    switch (kategori) {
      case 'Obat Bebas':
        return const Color(0xFF0E7490);
      case 'Bebas Terbatas':
        return const Color(0xFF1D4ED8);
      case 'Obat Keras':
        return _vicePink;
      case 'Suplemen':
        return const Color(0xFFD97706);
      default:
        return _vicePurple;
    }
  }

  IconData _ikonKategori(String kategori) {
    switch (kategori) {
      case 'Obat Bebas':
        return Icons.medication_rounded;
      case 'Bebas Terbatas':
        return Icons.healing_rounded;
      case 'Obat Keras':
        return Icons.vaccines_rounded;
      case 'Suplemen':
        return Icons.bolt_rounded;
      default:
        return Icons.medical_services_rounded;
    }
  }

  // Tombol '+' tambah pasien baru langsung dari halaman kasir
  Future<void> _dialogTambahPasienCepat() async {
    final namaCtrl = TextEditingController();
    final waCtrl = TextEditingController();
    final alamatCtrl = TextEditingController();

    final created = await showDialog<Pelanggan>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.person_add_alt_1_rounded, color: _vicePink),
            SizedBox(width: 8),
            Text(
              'Tambah Pasien Baru',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: _viceNight,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: namaCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama Pasien *',
                  hintText: 'Contoh: Ibu Ratna Sari',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: waCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'No. WhatsApp',
                  hintText: '0812xxxxxxxx',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: alamatCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alamat',
                  hintText: 'Alamat pasien',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _vicePink,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            onPressed: () async {
              final nama = namaCtrl.text.trim();
              if (nama.isEmpty) return;
              final kode =
                  'PSN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
              final baru = Pelanggan(
                kodePelanggan: kode,
                namaPelanggan: nama,
                nomorWa: waCtrl.text.trim().isEmpty ? '-' : waCtrl.text.trim(),
                alamat: alamatCtrl.text.trim().isEmpty
                    ? '-'
                    : alamatCtrl.text.trim(),
                createdAt: DateTime.now().toIso8601String(),
              );
              final id = await DatabaseHelper.instance.insertPelanggan(baru);
              if (!ctx.mounted) return;
              Navigator.pop(
                ctx,
                Pelanggan(
                  id: id,
                  kodePelanggan: baru.kodePelanggan,
                  namaPelanggan: baru.namaPelanggan,
                  nomorWa: baru.nomorWa,
                  alamat: baru.alamat,
                  createdAt: baru.createdAt,
                ),
              );
            },
            child: const Text(
              'Simpan & Pilih',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (created != null && mounted) {
      final list = await DatabaseHelper.instance.getAllPelanggan();
      if (!mounted) return;
      setState(() {
        _daftarPelanggan = list;
        _pelangganTerpilih = list.firstWhere(
          (p) => p.id == created.id,
          orElse: () => created,
        );
      });
      _snack('Pasien "${created.namaPelanggan}" terpilih', _vicePurple);
    }
  }

  // Dialog catatan aturan pakai / resep per item (dropdown preset + input manual)
  Future<void> _dialogCatatanItem(Produk p, {VoidCallback? onUpdated}) async {
    final id = p.id!;
    final existing = _catatanItem[id] ?? '';
    final ctrl = TextEditingController(text: existing);
    String? selectedPreset = _presetCatatan.contains(existing)
        ? existing
        : null;

    final hasil = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                'Catatan: ${p.nama}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: _viceNight,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pilih Cepat Aturan Pakai / Resep',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _vicePurple,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF5FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE9D5FF)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String?>(
                          value: selectedPreset,
                          isExpanded: true,
                          hint: const Text(
                            'Pilih template...',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF7E699A),
                            ),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                '-- Manual / Kosongkan template --',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                            ..._presetCatatan.map(
                              (preset) => DropdownMenuItem<String?>(
                                value: preset,
                                child: Text(
                                  preset,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: _viceNight,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            setDialogState(() {
                              selectedPreset = val;
                              if (val != null) {
                                ctrl.text = val;
                                ctrl.selection = TextSelection.fromPosition(
                                  TextPosition(offset: ctrl.text.length),
                                );
                              }
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ctrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Catatan manual / tambahan',
                        hintText: 'Contoh: Resep dr. Andi - 3x1 sesudah makan',
                      ),
                      onChanged: (val) {
                        if (selectedPreset != null && val != selectedPreset) {
                          setDialogState(() => selectedPreset = null);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                if (existing.isNotEmpty)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, ''),
                    child: const Text(
                      'Hapus',
                      style: TextStyle(
                        color: _vicePink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _vicePink,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                  child: const Text(
                    'Simpan Catatan',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (hasil != null && mounted) {
      setState(() {
        if (hasil.isEmpty) {
          _catatanItem.remove(id);
        } else {
          _catatanItem[id] = hasil;
        }
      });
      onUpdated?.call();
    }
  }

  // Widget gambar obat dengan dukungan URL, aset lokal (via ProdukImageHelper), file lokal, dan fallback ilustrasi
  Widget _buildFotoObat(Produk p, Color warnaGol) {
    final url = p.gambarUrl.trim();
    final fallbackWidget = Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            warnaGol.withValues(alpha: 0.14),
            _vicePurple.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              shape: BoxShape.circle,
            ),
            child: Icon(_ikonKategori(p.kategori), color: warnaGol, size: 26),
          ),
          const SizedBox(height: 4),
          Text(
            p.kodeProduk,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: warnaGol,
            ),
          ),
        ],
      ),
    );

    final resolvedPath = ProdukImageHelper.resolvePath(
      gambarUrl: url,
      kodeProduk: p.kodeProduk,
      namaProduk: p.nama,
    );

    if (resolvedPath.isNotEmpty &&
        (resolvedPath.startsWith('http://') ||
            resolvedPath.startsWith('https://') ||
            resolvedPath.startsWith('assets/') ||
            resolvedPath.startsWith('data:image'))) {
      return SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: ProdukImageHelper.buildImage(
          gambarUrl: url,
          kodeProduk: p.kodeProduk,
          namaProduk: p.nama,
          fallbackWidget: fallbackWidget,
        ),
      );
    }

    if (!kIsWeb && url.isNotEmpty) {
      final file = File(url);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, _, _) => fallbackWidget,
        );
      }
    }

    return fallbackWidget;
  }

  // Tambah obat ke keranjang dengan aturan apotek
  void _tambahKeCart(Produk produk) {
    final id = produk.id!;

    if (produk.isKedaluwarsa) {
      _snack(
        '${produk.nama} sudah kedaluwarsa, tidak boleh dijual!',
        const Color(0xFFBE123C),
      );
      return;
    }
    if (produk.stok <= 0) {
      _snack('Stok ${produk.nama} habis!', const Color(0xFFBE123C));
      return;
    }

    if (_cart.containsKey(id)) {
      setState(() {
        if (!_cart[id]!.tambahKuantiti()) {
          _snack(
            'Stok tidak cukup! Maksimal ${produk.nama} sebanyak ${produk.stok}',
            const Color(0xFFC2410C),
          );
        }
      });
      return;
    }

    if (produk.perluResep) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.vaccines_rounded, color: _vicePink, size: 26),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Validasi Resep Dokter',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _viceNight,
                    fontSize: 17,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            '${produk.nama} termasuk Obat Keras dan wajib disertai resep dokter.\n\nApakah pasien sudah menunjukkan resep yang valid?',
            style: const TextStyle(height: 1.4, color: Color(0xFF475569)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _vicePink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _cart[id] = CartItem(produk: produk));
              },
              child: const Text(
                'Resep Valid, Masukkan',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _cart[id] = CartItem(produk: produk));
  }

  void _kurangiDariCart(int idProduk) {
    setState(() {
      final item = _cart[idProduk];
      if (item == null) return;
      if (item.kuantiti > 1) {
        item.kurangiKuantiti();
      } else {
        _cart.remove(idProduk);
        _catatanItem.remove(idProduk);
      }
    });
  }

  void _hapusItemCart(int idProduk) {
    setState(() {
      _cart.remove(idProduk);
      _catatanItem.remove(idProduk);
    });
  }

  void _resetCart() {
    setState(() {
      _cart.clear();
      _catatanItem.clear();
      _pelangganTerpilih = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lebarLayar = MediaQuery.of(context).size.width;
    final isWideDesktop = lebarLayar >= 960;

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
                    color: _vicePink.withValues(alpha: 0.32),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.point_of_sale_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kasir Penjualan',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: _viceNight,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Ketuk obat untuk masuk keranjang',
                  style: TextStyle(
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
          if (_cart.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: _vicePink.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: IconButton(
                icon: const Icon(Icons.delete_sweep_rounded, color: _vicePink),
                tooltip: 'Kosongkan Keranjang',
                onPressed: _konfirmasiKosongkanKeranjang,
              ),
            ),
        ],
      ),
      body: isWideDesktop
          ? Row(
              children: [
                Expanded(
                  flex: 7,
                  child: _buildAreaKatalog(isDesktopSplit: true),
                ),
                Container(
                  width: 375,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: const Border(
                      left: BorderSide(color: Color(0xFFF3E8FF), width: 1.5),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _vicePurple.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(-4, 0),
                      ),
                    ],
                  ),
                  child: _buildPanelKeranjangDesktop(),
                ),
              ],
            )
          : _buildAreaKatalog(isDesktopSplit: false),

      // Bilah keranjang mengambang hanya untuk layar HP / tablet sempit
      bottomSheet: (!isWideDesktop && _cart.isNotEmpty)
          ? Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_viceNight, _vicePurple, _vicePink],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: _vicePink.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Badge(
                      label: Text(
                        '$_totalItemCart',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      backgroundColor: _viceOrange,
                      child: const Icon(
                        Icons.shopping_bag_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_totalItemCart Item di Keranjang',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.8),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _currency.format(_totalBelanjaCart),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: _vicePink,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text(
                      'Bayar',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                      ),
                    ),
                    onPressed: _tampilkanLembarKeranjang,
                  ),
                ],
              ),
            )
          : null,
    );
  }

  void _konfirmasiKosongkanKeranjang() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Kosongkan Keranjang?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Seluruh obat yang sudah dipilih di keranjang akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _vicePink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _resetCart();
            },
            child: const Text(
              'Kosongkan',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // Panel keranjang tetap di sisi kanan khusus tampilan laptop/desktop
  Widget _buildPanelKeranjangDesktop() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFF3E8FF))),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.shopping_bag_rounded,
                  color: _vicePink,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keranjang ($_totalItemCart Item)',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: _viceNight,
                      ),
                    ),
                    Text(
                      'Pasien: ${_pelangganTerpilih?.namaPelanggan ?? "Pasien Umum"}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF7E699A),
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
        Expanded(
          child: _cart.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 46,
                          color: Color(0xFFD8B4FE),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Keranjang masih kosong',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _vicePurple,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Klik kartu obat di sebelah kiri untuk menambahkannya ke transaksi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF7E699A),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: _cart.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = _cart.values.elementAt(index);
                    final prodId = item.produk.id!;
                    final catatan = _catatanItem[prodId] ?? '';
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF5FF),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0xFFE9D5FF)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.produk.nama,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: _viceNight,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_currency.format(item.hargaSatuanFinal)} x ${item.kuantiti}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF7E699A),
                                  ),
                                ),
                                Text(
                                  _currency.format(item.subtotal),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12.5,
                                    color: _vicePink,
                                  ),
                                ),
                                if (catatan.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    'Catatan: $catatan',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontStyle: FontStyle.italic,
                                      color: _vicePurple,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                padding: EdgeInsets.zero,
                                tooltip: 'Catatan Aturan Pakai / Resep',
                                icon: Icon(
                                  Icons.edit_note_rounded,
                                  color: catatan.isNotEmpty
                                      ? _vicePink
                                      : const Color(0xFF94A3B8),
                                  size: 20,
                                ),
                                onPressed: () =>
                                    _dialogCatatanItem(item.produk),
                              ),
                              IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.remove_circle_outline_rounded,
                                  color: _vicePink,
                                  size: 20,
                                ),
                                onPressed: () => _kurangiDariCart(prodId),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: Text(
                                  '${item.kuantiti}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                    color: _viceNight,
                                  ),
                                ),
                              ),
                              IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: _vicePurple,
                                  size: 20,
                                ),
                                onPressed: () => _tambahKeCart(item.produk),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFF3E8FF))),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Tagihan',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF5B4B75),
                    ),
                  ),
                  Text(
                    _currency.format(_totalBelanjaCart),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: _viceNight,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  gradient: _cart.isEmpty
                      ? null
                      : const LinearGradient(colors: [_vicePink, _viceOrange]),
                  color: _cart.isEmpty ? Colors.grey.shade300 : null,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _cart.isEmpty ? null : _tampilkanDialogPembayaran,
                  icon: const Icon(Icons.payments_rounded, color: Colors.white),
                  label: const Text(
                    'Proses Pembayaran',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAreaKatalog({required bool isDesktopSplit}) {
    return Column(
      children: [
        // 1. Kartu Dropdown Kasir Shift & Pilihan Pasien + Tombol '+' Pasien Cepat
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _activeCashierId == null
                  ? _vicePink.withValues(alpha: 0.45)
                  : const Color(0xFFF3E8FF),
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
              Expanded(
                flex: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF5FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _activeCashierId == null
                          ? _vicePink.withValues(alpha: 0.5)
                          : const Color(0xFFE9D5FF),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.badge_rounded,
                        size: 17,
                        color: _vicePurple,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int?>(
                            value: _activeCashierId,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _vicePink,
                              size: 20,
                            ),
                            hint: const Text(
                              'Pilih Kasir...',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: _vicePink,
                              ),
                            ),
                            items: _daftarKaryawan.map((k) {
                              return DropdownMenuItem<int?>(
                                value: k.id,
                                child: Text(
                                  k.namaKaryawan,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _viceNight,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) async {
                              if (val == null) return;
                              final terpilih = _daftarKaryawan.firstWhere(
                                (k) => k.id == val,
                              );
                              final prefs =
                                  await SharedPreferences.getInstance();
                              await prefs.setInt('id_kasir_aktif', val);
                              await prefs.setInt('active_cashier_id', val);
                              await prefs.setString(
                                'nama_kasir_aktif',
                                terpilih.namaKaryawan,
                              );
                              await prefs.setString(
                                'active_cashier_name',
                                terpilih.namaKaryawan,
                              );
                              setState(() {
                                _activeCashierId = val;
                                _activeCashierName = terpilih.namaKaryawan;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 6,
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF5FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE9D5FF)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<Pelanggan?>(
                            value: _pelangganTerpilih,
                            isExpanded: true,
                            icon: const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: _vicePink,
                              size: 20,
                            ),
                            hint: const Text(
                              'Pasien Umum',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _vicePurple,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem<Pelanggan?>(
                                value: null,
                                child: Text(
                                  'Pasien Umum',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _vicePurple,
                                  ),
                                ),
                              ),
                              ..._daftarPelanggan.map(
                                (p) => DropdownMenuItem<Pelanggan?>(
                                  value: p,
                                  child: Text(
                                    '${p.namaPelanggan} (${p.kodePelanggan})',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _viceNight,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) =>
                                setState(() => _pelangganTerpilih = val),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: 'Tambah Pasien Baru',
                      child: InkWell(
                        onTap: _dialogTambahPasienCepat,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE9D5FF)),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: _vicePink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // 2. Pencarian Obat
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
              decoration: InputDecoration(
                hintText: 'Cari nama obat, generik, atau kode...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFFA78BFA),
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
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
                          _muatKatalogProduk();
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
              ),
              onChanged: (val) {
                _keywordPencarian = val.trim();
                _muatKatalogProduk();
              },
            ),
          ),
        ),
        const SizedBox(height: 10),

        // 3. Filter Golongan Obat
        SizedBox(
          height: 36,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _kategoriList.length,
            itemBuilder: (context, index) {
              final isSelected = _kategoriTerpilih == index;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () {
                    _kategoriTerpilih = index;
                    _searchController.clear();
                    _keywordPencarian = '';
                    _muatKatalogProduk();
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
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),

        // 4. Grid Katalog Obat Responsif dengan Foto & Harga
        Expanded(
          child: FutureBuilder<List<Produk>>(
            future: _produkFuture,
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
                    child: Text(
                      'Gagal memuat obat: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _vicePink),
                    ),
                  ),
                );
              }
              final produkList = snapshot.data ?? [];
              if (produkList.isEmpty) {
                return const Center(
                  child: Text(
                    'Tidak ada obat yang cocok',
                    style: TextStyle(
                      color: _vicePurple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final lebarArea = constraints.maxWidth;
                  final jumlahKolom = lebarArea >= 1050
                      ? 4
                      : lebarArea >= 680
                      ? 3
                      : 2;

                  return GridView.builder(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      2,
                      16,
                      (!isDesktopSplit && _cart.isNotEmpty) ? 105 : 20,
                    ),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: jumlahKolom,
                      mainAxisExtent: 265,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: produkList.length,
                    itemBuilder: (context, index) {
                      final p = produkList[index];
                      final inCartQty = _cart[p.id]?.kuantiti ?? 0;
                      final tidakBisaDijual = p.stok <= 0 || p.isKedaluwarsa;
                      final hargaFinal =
                          p.hargaJual * (1 - p.diskonPersen / 100);
                      final warnaGol = _warnaKategori(p.kategori);

                      String infoStok;
                      Color warnaStok;
                      Color bgStok;
                      if (p.isKedaluwarsa) {
                        infoStok = 'KEDALUWARSA';
                        warnaStok = const Color(0xFFBE123C);
                        bgStok = const Color(0xFFFFE4E6);
                      } else if (p.stok <= 0) {
                        infoStok = 'Habis';
                        warnaStok = const Color(0xFFBE123C);
                        bgStok = const Color(0xFFFFE4E6);
                      } else if (p.stokMenipis) {
                        infoStok = 'Sisa ${p.stok}';
                        warnaStok = const Color(0xFFC2410C);
                        bgStok = const Color(0xFFFFEDD5);
                      } else {
                        infoStok = 'Stok ${p.stok}';
                        warnaStok = const Color(0xFF0E7490);
                        bgStok = const Color(0xFFCFFAFE);
                      }

                      return Opacity(
                        opacity: tidakBisaDijual ? 0.55 : 1,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: inCartQty > 0
                                  ? _vicePink
                                  : const Color(0xFFF3E8FF),
                              width: inCartQty > 0 ? 2.0 : 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (inCartQty > 0 ? _vicePink : _vicePurple)
                                    .withValues(
                                      alpha: inCartQty > 0 ? 0.14 : 0.05,
                                    ),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: InkWell(
                            onTap: () => _tambahKeCart(p),
                            borderRadius: BorderRadius.circular(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Area Foto Obat + Badge Golongan & Stok
                                SizedBox(
                                  height: 92,
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(17),
                                            ),
                                        child: _buildFotoObat(p, warnaGol),
                                      ),
                                      Positioned(
                                        top: 7,
                                        left: 7,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.92,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              7,
                                            ),
                                          ),
                                          child: Text(
                                            p.perluResep
                                                ? 'Rx ${p.kategori}'
                                                : p.kategori,
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: warnaGol,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 7,
                                        right: 7,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: bgStok,
                                            borderRadius: BorderRadius.circular(
                                              7,
                                            ),
                                          ),
                                          child: Text(
                                            infoStok,
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: warnaStok,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Detail Nama, Generik, Harga & Tombol
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.nama,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: _viceNight,
                                            height: 1.2,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (p.namaGenerik.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            p.namaGenerik,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: Color(0xFF7E699A),
                                            ),
                                          ),
                                        ],
                                        const Spacer(),

                                        // Harga Jual
                                        if (p.diskonPersen > 0)
                                          Text(
                                            _currency.format(p.hargaJual),
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                            ),
                                          ),
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.baseline,
                                          textBaseline: TextBaseline.alphabetic,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                _currency.format(hargaFinal),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: _vicePink,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              ' /${p.satuan}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 7),

                                        // Tombol aksi cepat (+ Tambah atau kontrol - / +)
                                        if (inCartQty == 0)
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: tidakBisaDijual
                                                  ? Colors.grey.shade200
                                                  : const Color(0xFFF3E8FF),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons
                                                      .add_shopping_cart_rounded,
                                                  size: 14,
                                                  color: tidakBisaDijual
                                                      ? Colors.grey
                                                      : _vicePurple,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  tidakBisaDijual
                                                      ? 'Tidak Tersedia'
                                                      : 'Tambah',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: tidakBisaDijual
                                                        ? Colors.grey
                                                        : _vicePurple,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        else
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  _vicePurple,
                                                  _vicePink,
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                InkWell(
                                                  onTap: () =>
                                                      _kurangiDariCart(p.id!),
                                                  child: const Padding(
                                                    padding: EdgeInsets.all(3),
                                                    child: Icon(
                                                      Icons.remove_rounded,
                                                      size: 16,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  '$inCartQty ${p.satuan}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 11.5,
                                                  ),
                                                ),
                                                InkWell(
                                                  onTap: () => _tambahKeCart(p),
                                                  child: const Padding(
                                                    padding: EdgeInsets.all(3),
                                                    child: Icon(
                                                      Icons.add_rounded,
                                                      size: 16,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // Bottom sheet rincian keranjang (untuk HP/tablet)
  void _tampilkanLembarKeranjang() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 16,
                left: 18,
                right: 18,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.82,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3E8FF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.shopping_bag_rounded,
                                color: _vicePink,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rincian Keranjang ($_totalItemCart Item)',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: _viceNight,
                                  ),
                                ),
                                Text(
                                  'Pasien: ${_pelangganTerpilih?.namaPelanggan ?? "Pasien Umum"}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF7E699A),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _cart.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, color: Color(0xFFF3E8FF)),
                        itemBuilder: (context, index) {
                          final item = _cart.values.elementAt(index);
                          final prodId = item.produk.id!;
                          final catatan = _catatanItem[prodId] ?? '';
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.produk.nama,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                          color: _viceNight,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_currency.format(item.hargaSatuanFinal)} x ${item.kuantiti} ${item.produk.satuan}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF7E699A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _currency.format(item.subtotal),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: _vicePink,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (catatan.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          'Catatan: $catatan',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontStyle: FontStyle.italic,
                                            color: _vicePurple,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.edit_note_rounded,
                                    color: catatan.isNotEmpty
                                        ? _vicePink
                                        : const Color(0xFF94A3B8),
                                    size: 20,
                                  ),
                                  tooltip: 'Catatan Aturan Pakai / Resep',
                                  onPressed: () => _dialogCatatanItem(
                                    item.produk,
                                    onUpdated: () => setModalState(() {}),
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFAF5FF),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE9D5FF),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        constraints: const BoxConstraints(
                                          minWidth: 34,
                                          minHeight: 34,
                                        ),
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(
                                          Icons.remove_rounded,
                                          color: _vicePink,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _kurangiDariCart(prodId);
                                          setModalState(() {});
                                          if (_cart.isEmpty) {
                                            Navigator.pop(sheetContext);
                                          }
                                        },
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                        ),
                                        child: Text(
                                          '${item.kuantiti}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 14,
                                            color: _viceNight,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        constraints: const BoxConstraints(
                                          minWidth: 34,
                                          minHeight: 34,
                                        ),
                                        padding: EdgeInsets.zero,
                                        icon: const Icon(
                                          Icons.add_rounded,
                                          color: _vicePurple,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _tambahKeCart(item.produk);
                                          setModalState(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Color(0xFF94A3B8),
                                    size: 20,
                                  ),
                                  tooltip: 'Hapus Item',
                                  onPressed: () {
                                    _hapusItemCart(prodId);
                                    setModalState(() {});
                                    if (_cart.isEmpty) {
                                      Navigator.pop(sheetContext);
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Tagihan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF5B4B75),
                          ),
                        ),
                        Text(
                          _currency.format(_totalBelanjaCart),
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: _viceNight,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_vicePink, _viceOrange],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: _vicePink.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _tampilkanDialogPembayaran();
                        },
                        child: const Text(
                          'Lanjutkan Pembayaran',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Dialog pembayaran (uang bayar & kembalian)
  void _tampilkanDialogPembayaran() {
    if (_activeCashierId == null || _activeCashierName == null) {
      _snack('Pilih nama kasir shift terlebih dahulu!', _vicePink);
      return;
    }

    final bayarController = TextEditingController();
    double nominalBayar = 0.0;
    String metodePembayaran = 'TUNAI';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final kembali = nominalBayar - _totalBelanjaCart;
            final isLunas = nominalBayar >= _totalBelanjaCart;

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Row(
                children: [
                  Icon(Icons.payments_rounded, color: _vicePink, size: 26),
                  SizedBox(width: 8),
                  Text(
                    'Pembayaran Kasir',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: _viceNight,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_viceNight, _vicePurple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Tagihan (${_pelangganTerpilih?.namaPelanggan ?? "Pasien Umum"})',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _currency.format(_totalBelanjaCart),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Metode Pembayaran',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _viceNight,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: ['TUNAI', 'QRIS', 'TRANSFER'].map((metode) {
                        final isSel = metodePembayaran == metode;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setDialogState(() {
                                metodePembayaran = metode;
                                if (metode != 'TUNAI') {
                                  nominalBayar = _totalBelanjaCart;
                                  bayarController.text = _totalBelanjaCart
                                      .toInt()
                                      .toString();
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: isSel
                                    ? const LinearGradient(
                                        colors: [_vicePink, _viceOrange],
                                      )
                                    : null,
                                color: isSel ? null : const Color(0xFFFAF5FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSel
                                      ? Colors.transparent
                                      : const Color(0xFFE9D5FF),
                                ),
                              ),
                              child: Text(
                                metode,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: isSel ? Colors.white : _vicePurple,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: bayarController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Nominal Uang Diterima',
                        prefixText: 'Rp ',
                        filled: true,
                        fillColor: const Color(0xFFFAF5FF),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onChanged: (val) {
                        final parsed = double.tryParse(val) ?? 0.0;
                        setDialogState(() => nominalBayar = parsed);
                      },
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          backgroundColor: const Color(0xFFF3E8FF),
                          label: const Text(
                            'Uang Pas',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _vicePurple,
                            ),
                          ),
                          onPressed: () {
                            setDialogState(() {
                              nominalBayar = _totalBelanjaCart;
                              bayarController.text = _totalBelanjaCart
                                  .toInt()
                                  .toString();
                            });
                          },
                        ),
                        ...[
                          20000,
                          50000,
                          100000,
                        ].where((n) => n >= _totalBelanjaCart).map((nom) {
                          return ActionChip(
                            backgroundColor: const Color(0xFFFAF5FF),
                            label: Text(
                              _currency.format(nom),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onPressed: () {
                              setDialogState(() {
                                nominalBayar = nom.toDouble();
                                bayarController.text = nom.toString();
                              });
                            },
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isLunas
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFFFF1F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isLunas
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFFFECDD3),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isLunas ? 'Kembalian' : 'Kurang Bayar',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: isLunas
                                  ? const Color(0xFF065F46)
                                  : const Color(0xFF9F1239),
                            ),
                          ),
                          Text(
                            _currency.format(kembali.abs()),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: isLunas
                                  ? const Color(0xFF059669)
                                  : _vicePink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isLunas ? _vicePink : Colors.grey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                  onPressed: !isLunas
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          await _eksekusiSimpanTransaksi(
                            nominalBayar,
                            kembali,
                            metodePembayaran,
                          );
                        },
                  child: const Text(
                    'Selesaikan Transaksi',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Simpan transaksi ke SQLite & potong stok otomatis
  Future<void> _eksekusiSimpanTransaksi(
    double nominalBayar,
    double kembali,
    String metode,
  ) async {
    try {
      final nomorFaktur = await DatabaseHelper.instance.generateNomorFaktur();
      final nowStr = DateTime.now().toIso8601String();
      final totalBelanja = _totalBelanjaCart;
      final namaPasien = _pelangganTerpilih?.namaPelanggan;

      final trx = Transaksi(
        nomorFaktur: nomorFaktur,
        tanggalTransaksi: nowStr,
        idKaryawan: _activeCashierId!,
        idPelanggan: _pelangganTerpilih?.id,
        totalItem: _totalItemCart,
        totalBelanja: totalBelanja,
        nominalBayar: nominalBayar,
        nominalKembali: kembali,
        metodePembayaran: metode,
        statusTransaksi: 'SELESAI',
        namaKaryawan: _activeCashierName!,
        namaPelanggan: namaPasien,
      );

      final details = _cart.values.map((item) {
        final catatan = _catatanItem[item.produk.id!];
        final namaDenganCatatan = (catatan != null && catatan.isNotEmpty)
            ? '${item.produk.nama} ($catatan)'
            : item.produk.nama;
        return DetailTransaksi(
          idTransaksi: 0,
          idProduk: item.produk.id!,
          namaProduk: namaDenganCatatan,
          hargaSatuan: item.hargaSatuanFinal,
          hargaBeli: item.produk.hargaBeli,
          jumlahQty: item.kuantiti,
          subtotal: item.subtotal,
        );
      }).toList();

      await DatabaseHelper.instance.simpanTransaksi(trx, details);

      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF10B981),
                size: 30,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Transaksi Berhasil!',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _viceNight,
                  ),
                ),
              ),
            ],
          ),
          content: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF5FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE9D5FF)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nomorFaktur,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: _vicePurple,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Waktu: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Kasir: $_activeCashierName',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Pasien: ${namaPasien ?? "Pasien Umum"}',
                  style: const TextStyle(fontSize: 12),
                ),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Belanja:',
                      style: TextStyle(fontSize: 12),
                    ),
                    Text(
                      _currency.format(totalBelanja),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Uang Bayar:', style: TextStyle(fontSize: 12)),
                    Text(
                      _currency.format(nominalBayar),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Kembalian:',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      _currency.format(kembali),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: _vicePurple,
                side: const BorderSide(color: _vicePurple),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              icon: const Icon(Icons.receipt_long_rounded, size: 17),
              label: const Text('Lihat Struk'),
              onPressed: () {
                Navigator.pop(ctx);
                _resetCart();
                _muatKatalogProduk();
                ThermalReceiptHelper.showThermalPreviewDialog(
                  context,
                  transaksi: trx,
                  details: details,
                );
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _vicePink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _resetCart();
                _muatKatalogProduk();
              },
              child: const Text(
                'Transaksi Baru',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        _snack('Gagal menyimpan transaksi: $e', const Color(0xFFBE123C));
      }
    }
  }
}
