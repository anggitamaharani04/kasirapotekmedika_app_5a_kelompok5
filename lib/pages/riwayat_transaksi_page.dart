// Layar Riwayat Penjualan, Analitik Obat Terlaris & Ekspor CSV
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/transaksi.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() => _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState extends State<RiwayatTransaksiPage> {
  static const _bgLight = Color(0xFFF8FAFC);
  static const _surfaceWhite = Color(0xFFFFFFFF);
  static const _emeraldDark = Color(0xFF064E3B);
  static const _tealAccent = Color(0xFF0D9488);
  static const _mintSoft = Color(0xFFCCFBF1);
  static const _borderSoft = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF64748B);
  static const _dangerColor = Color(0xFFBE123C);

  static const _namaBulan = [
    '',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static const _daftarPeriode = ['Harian', 'Mingguan', 'Bulanan', 'Tahunan'];
  String _periodeTerpilih = 'Harian';

  late Future<List<Transaksi>> _transaksiFuture;
  late Future<JsonMap> _rekapPeriodeFuture;
  late Future<List<JsonMap>> _topProdukFuture;

  @override
  void initState() {
    super.initState();
    _muatDataRiwayat();
  }

  void _muatDataRiwayat() {
    setState(() {
      _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();
      _rekapPeriodeFuture = DatabaseHelper.instance.getRekapLaporan(
        _periodeTerpilih,
      );
      _topProdukFuture = DatabaseHelper.instance.getTopProdukTerlaris(limit: 5);
    });
  }

  bool _masukPeriode(String isoString, String periode) {
    try {
      final dt = DateTime.parse(isoString);
      final now = DateTime.now();

      switch (periode) {
        case 'Mingguan':
          final awalMinggu = DateTime(
            now.year,
            now.month,
            now.day,
          ).subtract(const Duration(days: 6));
          final tgl = DateTime(dt.year, dt.month, dt.day);
          return !tgl.isBefore(awalMinggu) &&
              !tgl.isAfter(DateTime(now.year, now.month, now.day));
        case 'Bulanan':
          return dt.year == now.year && dt.month == now.month;
        case 'Tahunan':
          return dt.year == now.year;
        case 'Harian':
        default:
          return dt.year == now.year &&
              dt.month == now.month &&
              dt.day == now.day;
      }
    } catch (_) {
      return true;
    }
  }

  String _labelPeriodeSingkat(String periode) {
    final now = DateTime.now();
    switch (periode) {
      case 'Mingguan':
        return '7 Hari Terakhir';
      case 'Bulanan':
        return '${_namaBulan[now.month]} ${now.year}';
      case 'Tahunan':
        return 'Tahun ${now.year}';
      case 'Harian':
      default:
        return '${now.day.toString().padLeft(2, '0')} ${_namaBulan[now.month].substring(0, 3)} ${now.year}';
    }
  }

  String _formatTanggal(String isoString) {
    try {
      final dt = DateTime.parse(isoString);
      final jam = dt.hour.toString().padLeft(2, '0');
      final menit = dt.minute.toString().padLeft(2, '0');
      final tgl = dt.day.toString().padLeft(2, '0');
      final bln = _namaBulan[dt.month].substring(0, 3);
      return '$tgl $bln ${dt.year}, $jam:$menit';
    } catch (_) {
      return isoString;
    }
  }

  Widget _barisNominal(
    String label,
    double nilai, {
    bool tebal = false,
    Color? warna,
    double ukuran = 12.5,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: ukuran,
              fontWeight: tebal ? FontWeight.w800 : FontWeight.w500,
              color: tebal ? _textPrimary : _textMuted,
            ),
          ),
          Text(
            _currency.format(nilai),
            style: TextStyle(
              fontSize: ukuran,
              fontWeight: tebal ? FontWeight.w900 : FontWeight.w700,
              color: warna ?? _textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // Dialog rincian obat pada satu faktur
  void _tampilkanDetailTransaksi(Transaksi trx) async {
    final details = await DatabaseHelper.instance.getDetailTransaksi(trx.id!);
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: _surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _mintSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: _emeraldDark,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trx.nomorFaktur,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _textPrimary,
                      ),
                    ),
                    Text(
                      _formatTanggal(trx.tanggalTransaksi),
                      style: const TextStyle(fontSize: 11, color: _textMuted),
                    ),
                  ],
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
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _bgLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _borderSoft),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kasir: ${trx.namaKaryawan ?? "Kasir"}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pasien: ${trx.namaPelanggan ?? "Pasien Umum"}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Metode: ${trx.metodePembayaran}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _emeraldDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Rincian Obat Terjual',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ...details.map(
                  (d) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.namaProduk,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: _textPrimary,
                                ),
                              ),
                              Text(
                                '${_currency.format(d.hargaSatuan)} x ${d.jumlahQty}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _currency.format(d.subtotal),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _emeraldDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 22, color: _borderSoft),
                _barisNominal(
                  'Total Tagihan',
                  trx.totalBelanja,
                  tebal: true,
                  warna: _emeraldDark,
                  ukuran: 14.5,
                ),
                _barisNominal('Nominal Bayar', trx.nominalBayar),
                _barisNominal(
                  'Kembalian',
                  trx.nominalKembali,
                  tebal: true,
                  warna: _tealAccent,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup', style: TextStyle(color: _textMuted)),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _emeraldDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              icon: const Icon(Icons.print_rounded, size: 16),
              label: const Text(
                'Struk 58mm',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                ThermalReceiptHelper.showThermalPreviewDialog(
                  context,
                  transaksi: trx,
                  details: details,
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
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
                Icons.receipt_long_rounded,
                color: _emeraldDark,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Riwayat & Laporan',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: _textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Rekap harian, mingguan, bulanan & tahunan',
                  style: TextStyle(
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
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: _bgLight,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: _borderSoft),
            ),
            child: IconButton(
              icon: const Icon(Icons.table_view_rounded, color: _emeraldDark),
              tooltip: 'Ekspor Rekap CSV',
              onPressed: () async {
                final listTrx = await _transaksiFuture;
                if (!context.mounted) return;
                ThermalReceiptHelper.showCsvExportDialog(
                  context,
                  listTransaksi: listTrx,
                );
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: _bgLight,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: _borderSoft),
            ),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded, color: _emeraldDark),
              tooltip: 'Segarkan Laporan',
              onPressed: _muatDataRiwayat,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _tealAccent,
        backgroundColor: _surfaceWhite,
        onRefresh: () async => _muatDataRiwayat(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pilihan Periode Laporan: Harian, Mingguan, Bulanan, Tahunan
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _daftarPeriode.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final periode = _daftarPeriode[idx];
                    final aktif = _periodeTerpilih == periode;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _periodeTerpilih = periode;
                          _rekapPeriodeFuture = DatabaseHelper.instance
                              .getRekapLaporan(periode);
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: aktif ? _emeraldDark : _surfaceWhite,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: aktif ? _emeraldDark : _borderSoft,
                          ),
                        ),
                        child: Text(
                          periode,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: aktif ? Colors.white : _textMuted,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // 1. Banner Rekap Omzet Sesuai Periode Terpilih
              FutureBuilder<JsonMap>(
                future: _rekapPeriodeFuture,
                builder: (context, snapshot) {
                  final omzet =
                      (snapshot.data?['total_omzet'] as num?)?.toDouble() ??
                      0.0;
                  final totalTrx =
                      (snapshot.data?['total_transaksi'] as num?)?.toInt() ?? 0;
                  final totalItem =
                      (snapshot.data?['total_item_terjual'] as num?)?.toInt() ??
                      0;

                  Widget statKotak(
                    IconData icon,
                    String label,
                    String nilai,
                    Color warnaIkon,
                  ) {
                    return Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(icon, color: warnaIkon, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    label,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.82,
                                      ),
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  Text(
                                    nilai,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_emeraldDark, _tealAccent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: _emeraldDark.withValues(alpha: 0.18),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -20,
                          top: -25,
                          child: Container(
                            width: 115,
                            height: 115,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _mintSoft.withValues(alpha: 0.16),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.auto_awesome_rounded,
                                        color: _mintSoft,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Omzet $_periodeTerpilih',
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
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.16,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.25,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      _labelPeriodeSingkat(_periodeTerpilih),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _currency.format(omzet),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  statKotak(
                                    Icons.receipt_rounded,
                                    'Total Faktur',
                                    '$totalTrx Trx',
                                    _mintSoft,
                                  ),
                                  const SizedBox(width: 10),
                                  statKotak(
                                    Icons.medication_rounded,
                                    'Obat Terjual',
                                    '$totalItem Item',
                                    Colors.white,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),

              // 2. Analitik obat terlaris
              const Row(
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: _tealAccent,
                    size: 21,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Top Obat Terlaris',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: _textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FutureBuilder<List<JsonMap>>(
                future: _topProdukFuture,
                builder: (context, snapshot) {
                  final topList = snapshot.data ?? [];
                  if (topList.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _surfaceWhite,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _borderSoft),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.insights_rounded,
                            color: _tealAccent,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Belum ada data penjualan obat.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final maxQty =
                      (topList.first['total_qty'] as num?)?.toInt() ?? 1;

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _surfaceWhite,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _borderSoft),
                      boxShadow: [
                        BoxShadow(
                          color: _emeraldDark.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: List.generate(topList.length, (i) {
                        final row = topList[i];
                        final nama = row['nama_produk']?.toString() ?? 'Obat';
                        final totalQty =
                            (row['total_qty'] as num?)?.toInt() ?? 0;
                        final totalOmzet =
                            (row['total_omzet'] as num?)?.toDouble() ?? 0.0;
                        final rasio = maxQty > 0 ? totalQty / maxQty : 0.0;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: i == 0 ? _emeraldDark : _mintSoft,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  '#${i + 1}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: i == 0 ? Colors.white : _emeraldDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            nama,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: _textPrimary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _currency.format(totalOmzet),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: _emeraldDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            child: LinearProgressIndicator(
                                              value: rasio,
                                              minHeight: 5,
                                              backgroundColor: _bgLight,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    i == 0
                                                        ? _emeraldDark
                                                        : _tealAccent,
                                                  ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '$totalQty Pcs',
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: _textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),

              // 3. Daftar faktur transaksi sesuai periode terpilih
              Row(
                children: [
                  const Icon(
                    Icons.history_rounded,
                    color: _emeraldDark,
                    size: 21,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Daftar Faktur ($_periodeTerpilih)',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: _textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FutureBuilder<List<Transaksi>>(
                future: _transaksiFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(color: _tealAccent),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Terjadi kesalahan: ${snapshot.error}',
                        style: const TextStyle(color: _dangerColor),
                      ),
                    );
                  }
                  final semuaTrx = snapshot.data ?? [];
                  final daftar = semuaTrx
                      .where(
                        (t) =>
                            _masukPeriode(t.tanggalTransaksi, _periodeTerpilih),
                      )
                      .toList();

                  if (daftar.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      decoration: BoxDecoration(
                        color: _surfaceWhite,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _borderSoft),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(
                              color: _mintSoft,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.receipt_long_rounded,
                              size: 38,
                              color: _emeraldDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Belum ada transaksi pada periode $_periodeTerpilih',
                            style: const TextStyle(
                              color: _emeraldDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Transaksi dari menu Kasir akan otomatis muncul di sini.',
                            style: TextStyle(color: _textMuted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: daftar.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final trx = daftar[index];
                      final metode = trx.metodePembayaran.toUpperCase();
                      final Color warnaBadge;
                      final Color bgBadge;
                      if (metode == 'TUNAI') {
                        warnaBadge = _emeraldDark;
                        bgBadge = _mintSoft;
                      } else if (metode == 'QRIS') {
                        warnaBadge = _tealAccent;
                        bgBadge = const Color(0xFFE0F2FE);
                      } else {
                        warnaBadge = const Color(0xFF0F766E);
                        bgBadge = const Color(0xFFF0FDFA);
                      }

                      return Container(
                        decoration: BoxDecoration(
                          color: _surfaceWhite,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _borderSoft),
                          boxShadow: [
                            BoxShadow(
                              color: _emeraldDark.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _tampilkanDetailTransaksi(trx),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _mintSoft.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.point_of_sale_rounded,
                                    color: _emeraldDark,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              trx.nomorFaktur,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                                color: _textPrimary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: bgBadge,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              metode,
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                                color: warnaBadge,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${_formatTanggal(trx.tanggalTransaksi)} • ${trx.totalItem} Item',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: _textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Kasir: ${trx.namaKaryawan ?? "-"} • ${trx.namaPelanggan ?? "Pasien Umum"}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: _textMuted,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      _currency.format(trx.totalBelanja),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: _emeraldDark,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Detail',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: _tealAccent,
                                          ),
                                        ),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 15,
                                          color: _tealAccent,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
