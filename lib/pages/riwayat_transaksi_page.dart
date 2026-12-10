// Layar Riwayat Penjualan, Analitik Obat Terlaris & Ekspor CSV
// Tema: Vice City Sunset (GTA VI Inspired Palette)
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
  static const _vicePink = Color(0xFFFF2A85);
  static const _viceOrange = Color(0xFFFF7B54);
  static const _vicePurple = Color(0xFF4C1D95);
  static const _viceNight = Color(0xFF1E1B4B);
  static const _viceCyan = Color(0xFF06B6D4);
  static const _warnaLatar = Color(0xFFFDF8FF);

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
    locale: 'en_US',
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
              color: tebal ? _viceNight : const Color(0xFF64748B),
            ),
          ),
          Text(
            _currency.format(nilai),
            style: TextStyle(
              fontSize: ukuran,
              fontWeight: tebal ? FontWeight.w900 : FontWeight.w700,
              color: warna ?? _viceNight,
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: _vicePink,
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
                        color: _viceNight,
                      ),
                    ),
                    Text(
                      _formatTanggal(trx.tanggalTransaksi),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF7E699A),
                      ),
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
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF5FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE9D5FF)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kasir: ${trx.namaKaryawan ?? "Kasir"}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pasien: ${trx.namaPelanggan ?? "Pasien Umum"}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Metode: ${trx.metodePembayaran}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _vicePurple,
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
                    color: _viceNight,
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
                                  color: _viceNight,
                                ),
                              ),
                              Text(
                                '${_currency.format(d.hargaSatuan)} x ${d.jumlahQty}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF7E699A),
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
                            color: _vicePurple,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 22),
                _barisNominal(
                  'Total Tagihan',
                  trx.totalBelanja,
                  tebal: true,
                  warna: _vicePink,
                  ukuran: 14.5,
                ),
                _barisNominal('Nominal Bayar', trx.nominalBayar),
                _barisNominal(
                  'Kembalian',
                  trx.nominalKembali,
                  tebal: true,
                  warna: const Color(0xFF059669),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _vicePink,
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
                Icons.receipt_long_rounded,
                color: Colors.white,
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
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: _viceNight,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Rekap harian, mingguan, bulanan & tahunan',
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
          Container(
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E8FF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: IconButton(
              icon: const Icon(Icons.table_view_rounded, color: _vicePurple),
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
              color: const Color(0xFFF3E8FF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded, color: _vicePurple),
              tooltip: 'Segarkan Laporan',
              onPressed: _muatDataRiwayat,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _vicePink,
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
                          gradient: aktif
                              ? const LinearGradient(
                                  colors: [_vicePurple, _vicePink],
                                )
                              : null,
                          color: aktif ? null : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: aktif
                                ? Colors.transparent
                                : const Color(0xFFE9D5FF),
                          ),
                        ),
                        child: Text(
                          periode,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: aktif ? Colors.white : _vicePurple,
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
                                        alpha: 0.78,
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
                        colors: [
                          _viceNight,
                          _vicePurple,
                          _vicePink,
                          _viceOrange,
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
                        Positioned(
                          right: -20,
                          top: -25,
                          child: Container(
                            width: 115,
                            height: 115,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFFFDE047)
                                      .withValues(alpha: 0.32),
                                  _vicePink.withValues(alpha: 0.05),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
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
                                        color: Color(0xFFFDE047),
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Omzet $_periodeTerpilih',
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
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _viceNight.withValues(alpha: 0.38),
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
                                    const Color(0xFF67E8F9),
                                  ),
                                  const SizedBox(width: 10),
                                  statKotak(
                                    Icons.medication_rounded,
                                    'Obat Terjual',
                                    '$totalItem Item',
                                    const Color(0xFFFDE047),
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
                    color: _vicePink,
                    size: 21,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Top Obat Terlaris',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: _viceNight,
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF3E8FF)),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.insights_rounded,
                            color: Color(0xFFA78BFA),
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Belum ada data penjualan obat.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF7E699A),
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
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFF3E8FF)),
                      boxShadow: [
                        BoxShadow(
                          color: _vicePurple.withValues(alpha: 0.05),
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
                                  gradient: i == 0
                                      ? const LinearGradient(
                                          colors: [_vicePink, _viceOrange],
                                        )
                                      : null,
                                  color: i == 0
                                      ? null
                                      : const Color(0xFFF3E8FF),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  '#${i + 1}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: i == 0 ? Colors.white : _vicePurple,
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
                                              color: _viceNight,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _currency.format(totalOmzet),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: _vicePink,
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
                                              backgroundColor: const Color(
                                                0xFFF3E8FF,
                                              ),
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    i == 0
                                                        ? _vicePink
                                                        : _vicePurple,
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
                                            color: Color(0xFF7E699A),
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
                    color: _vicePurple,
                    size: 21,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Daftar Faktur ($_periodeTerpilih)',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: _viceNight,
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
                        child: CircularProgressIndicator(color: _vicePink),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Terjadi kesalahan: ${snapshot.error}',
                        style: const TextStyle(color: _vicePink),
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFF3E8FF)),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF3E8FF),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.receipt_long_rounded,
                              size: 38,
                              color: _vicePink,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Belum ada transaksi pada periode $_periodeTerpilih',
                            style: const TextStyle(
                              color: _vicePurple,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Transaksi dari menu Kasir akan otomatis muncul di sini.',
                            style: TextStyle(
                              color: Color(0xFF7E699A),
                              fontSize: 11.5,
                            ),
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
                        warnaBadge = const Color(0xFF047857);
                        bgBadge = const Color(0xFFD1FAE5);
                      } else if (metode == 'QRIS') {
                        warnaBadge = _vicePink;
                        bgBadge = const Color(0xFFFCE7F3);
                      } else {
                        warnaBadge = const Color(0xFF1D4ED8);
                        bgBadge = const Color(0xFFDBEAFE);
                      }

                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFF3E8FF)),
                          boxShadow: [
                            BoxShadow(
                              color: _vicePurple.withValues(alpha: 0.04),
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
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFF3E8FF),
                                        Color(0xFFFCE7F3),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.point_of_sale_rounded,
                                    color: _vicePurple,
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
                                                color: _viceNight,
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
                                          color: Color(0xFF7E699A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Kasir: ${trx.namaKaryawan ?? "-"} • ${trx.namaPelanggan ?? "Pasien Umum"}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF64748B),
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
                                        color: _vicePink,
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
                                            color: _viceCyan,
                                          ),
                                        ),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 15,
                                          color: _viceCyan,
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
