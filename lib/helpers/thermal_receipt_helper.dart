// Helper: render foto obat (Base64/URL), struk thermal 58mm (32 karakter),
// dan ekspor laporan file CSV untuk Kasir Apotek
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/transaksi.dart';

class ThermalReceiptHelper {
  static const _bgLight = Color(0xFFF8FAFC);
  static const _surfaceWhite = Color(0xFFFFFFFF);
  static const _emeraldDark = Color(0xFF064E3B);
  static const _tealAccent = Color(0xFF0D9488);
  static const _mintSoft = Color(0xFFCCFBF1);
  static const _borderSoft = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF64748B);

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // ===== 1. RENDERER GAMBAR OBAT (BASE64 KAMERA/GALERI & URL WEB) =====
  static Widget buildProductImage(
    String gambarUrl, {
    double? height,
    double? width,
    BoxFit fit = BoxFit.cover,
  }) {
    final fallbackBox = Container(
      height: height,
      width: width,
      color: _bgLight,
      alignment: Alignment.center,
      child: const Icon(
        Icons.medication_outlined,
        size: 36,
        color: _tealAccent,
      ),
    );

    if (gambarUrl.trim().isEmpty) return fallbackBox;

    // Foto dari kamera/galeri (Data URI Base64)
    if (gambarUrl.startsWith('data:image')) {
      try {
        final commaIdx = gambarUrl.indexOf(',');
        final b64Payload = commaIdx != -1
            ? gambarUrl.substring(commaIdx + 1)
            : gambarUrl;
        final bytes = base64Decode(b64Payload);
        return Image.memory(
          bytes,
          height: height,
          width: width,
          fit: fit,
          errorBuilder: (context, error, stack) => fallbackBox,
        );
      } catch (_) {
        return fallbackBox;
      }
    }

    // Foto dari URL internet
    return Image.network(
      gambarUrl,
      height: height,
      width: width,
      fit: fit,
      errorBuilder: (context, error, stack) => fallbackBox,
    );
  }

  // ===== 2. IDENTITAS APOTEK DARI SHAREDPREFERENCES =====
  static Future loadProfilToko() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'nama_toko': prefs.getString('nama_toko') ?? 'Apotek Kelompok 5',
      'alamat_toko':
          prefs.getString('alamat_toko') ??
          'Jl. Brigjend H. Hasan Basry, Banjarmasin',
      'no_wa': prefs.getString('no_wa') ?? '081234567890',
      'nama_apoteker': prefs.getString('nama_apoteker') ?? '',
      'no_sipa': prefs.getString('no_sipa') ?? '',
      'footer_struk': prefs.getString('footer_struk') ?? 'Semoga lekas sembuh. Obat yang sudah dibeli tidak dapat dikembalikan.',
    };
  }

  // Rata tengah satu baris 32 karakter
  static String _center32(String text) {
    final clean = text.trim();
    if (clean.length >= 32) return clean.substring(0, 32);
    final padLeft = ((32 - clean.length) ~/ 2) + clean.length;
    return clean.padLeft(padLeft).padRight(32);
  }

  // Rata tengah dengan pemotongan per kata ke beberapa baris
  static String _centerWrap32(String text) {
    final words = text.trim().split(RegExp(r'\s+'));
    final lines = <String>[];
    var current = '';
    for (final w in words) {
      if (current.isEmpty) {
        current = w;
      } else if (current.length + 1 + w.length <= 32) {
        current = '$current $w';
      } else {
        lines.add(current);
        current = w;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines.map(_center32).join('\n');
  }

  // Rata kiri-kanan 32 karakter
  static String _leftRight32(String left, String right) {
    final maxLeft = 32 - right.length - 1;
    final safeLeft = left.length > maxLeft && maxLeft > 0
        ? left.substring(0, maxLeft)
        : left;
    final spaces = 32 - safeLeft.length - right.length;
    return '$safeLeft${' ' * (spaces > 0 ? spaces : 1)}$right';
  }

  // ===== 3. GENERATOR TEKS STRUK THERMAL 58MM =====
  static String generateThermalText58mm({
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
    required Map profilToko,
  }) {
    final sb = StringBuffer();
    final namaToko = (profilToko['nama_toko'] ?? 'Apotek').toString();
    final alamatToko = (profilToko['alamat_toko'] ?? 'Banjarmasin').toString();
    final noWa = (profilToko['no_wa'] ?? '').toString();
    final apoteker = (profilToko['nama_apoteker'] ?? '').toString();
    final sipa = (profilToko['no_sipa'] ?? '').toString();
    final footerStruk = (profilToko['footer_struk'] ?? 'Terima kasih!')
        .toString();

    String tglFormatted = transaksi.tanggalTransaksi;
    try {
      final dt = DateTime.parse(transaksi.tanggalTransaksi);
      tglFormatted = DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (_) {}

    sb.writeln('================================');
    sb.writeln(_centerWrap32(namaToko.toUpperCase()));
    sb.writeln(_centerWrap32(alamatToko));
    if (noWa.isNotEmpty) sb.writeln(_center32('Telp/WA: $noWa'));
    if (apoteker.isNotEmpty) sb.writeln(_center32('Apoteker: $apoteker'));
    if (sipa.isNotEmpty) sb.writeln(_center32('SIPA: $sipa'));
    sb.writeln('================================');
    sb.writeln(_leftRight32('No Faktur:', transaksi.nomorFaktur));
    sb.writeln(_leftRight32('Tanggal:', tglFormatted));
    sb.writeln(_leftRight32('Kasir:', transaksi.namaKaryawan ?? 'Kasir'));
    sb.writeln(_leftRight32('Pasien:', transaksi.namaPelanggan ?? 'Umum'));
    sb.writeln(_leftRight32('Metode:', transaksi.metodePembayaran));
    sb.writeln('--------------------------------');

    for (final item in details) {
      final nama = item.namaProduk.length > 32
          ? item.namaProduk.substring(0, 32)
          : item.namaProduk;
      sb.writeln(nama);
      final qtyHarga =
          ' ${item.jumlahQty} x ${_currency.format(item.hargaSatuan)}';
      final subStr = _currency.format(item.subtotal);
      sb.writeln(_leftRight32(qtyHarga, subStr));
    }

    sb.writeln('--------------------------------');
    sb.writeln(_leftRight32('Total Item:', '${transaksi.totalItem} Pcs'));
    sb.writeln(
      _leftRight32('TOTAL TAGIHAN:', _currency.format(transaksi.totalBelanja)),
    );
    sb.writeln(
      _leftRight32('BAYAR:', _currency.format(transaksi.nominalBayar)),
    );
    sb.writeln(
      _leftRight32('KEMBALIAN:', _currency.format(transaksi.nominalKembali)),
    );
    sb.writeln('================================');
    sb.writeln(_centerWrap32(footerStruk));
    sb.writeln(_center32('*** LUNAS ***'));

    return sb.toString();
  }

  // ===== 4. GENERATOR LAPORAN CSV =====
  static String _csv(String v) => '"${v.replaceAll('"', '""')}"';

  static String generateCsvReport(List<Transaksi> listTransaksi) {
    final sb = StringBuffer();
    sb.writeln(
      'Nomor Faktur,Tanggal Transaksi,Kasir,Pasien,Metode Pembayaran,Total Item,Total Belanja (Rp),Nominal Bayar (Rp),Kembalian (Rp)',
    );
    for (final t in listTransaksi) {
      sb.writeln(
        '${_csv(t.nomorFaktur)},${_csv(t.tanggalTransaksi)},${_csv(t.namaKaryawan ?? 'Kasir')},${_csv(t.namaPelanggan ?? 'Pasien Umum')},${_csv(t.metodePembayaran)},${t.totalItem},${t.totalBelanja.toInt()},${t.nominalBayar.toInt()},${t.nominalKembali.toInt()}',
      );
    }
    return sb.toString();
  }

  // ===== 5. DIALOG PREVIEW STRUK THERMAL 58MM =====
  static Future<void> showThermalPreviewDialog(
    BuildContext context, {
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
  }) async {
    final profilToko = await loadProfilToko();
    final teksStruk = generateThermalText58mm(
      transaksi: transaksi,
      details: details,
      profilToko: profilToko,
    );

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: _surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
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
                  Icons.print_outlined,
                  color: _emeraldDark,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Struk Thermal 58mm',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _bgLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _borderSoft),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SelectableText(
                      teksStruk,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 11.5,
                        height: 1.35,
                        color: _textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Format monospaced 32 kolom untuk printer thermal 58mm.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: _textMuted),
                ),
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: _emeraldDark),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text(
                'Salin',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: teksStruk));
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'Teks struk berhasil disalin!',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    backgroundColor: _emeraldDark,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: _tealAccent),
              icon: const Icon(Icons.chat_outlined, size: 16),
              label: const Text(
                'Kirim WA',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                final encoded = Uri.encodeComponent('```\n$teksStruk\n```');
                final waUri = Uri.parse('https://wa.me/?text=$encoded');
                await launchUrl(waUri, mode: LaunchMode.externalApplication);
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _emeraldDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
              ),
              icon: const Icon(Icons.bluetooth_connected_rounded, size: 16),
              label: const Text(
                'Cetak 58mm',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Mengirim struk ${transaksi.nomorFaktur} ke printer thermal 58mm...',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    backgroundColor: _emeraldDark,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  // ===== 6. DOWNLOAD FILE .CSV & DIALOG EKSPOR REKAP PENJUALAN =====
  static Future<void> _downloadCsvFile(String csvData) async {
    final csvWithBom = '\uFEFF$csvData';
    final uri = Uri.dataFromString(
      csvWithBom,
      mimeType: 'text/csv',
      encoding: utf8,
    );
    await launchUrl(uri, mode: LaunchMode.platformDefault);
  }

  static Future<void> showCsvExportDialog(
    BuildContext context, {
    required List<Transaksi> listTransaksi,
  }) async {
    final csvData = generateCsvReport(listTransaksi);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: _surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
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
                  Icons.table_view_rounded,
                  color: _emeraldDark,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Ekspor Rekap Penjualan (CSV)',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: _textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total ${listTransaksi.length} faktur siap diunduh sebagai file .csv untuk Excel / Google Sheets:',
                  style: const TextStyle(fontSize: 12, color: _textMuted),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _emeraldDark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    csvData,
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 10.5,
                      color: _mintSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup', style: TextStyle(color: _textMuted)),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: _tealAccent),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text(
                'Salin Teks',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csvData));
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'Teks CSV disalin ke clipboard!',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    backgroundColor: _emeraldDark,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: _tealAccent),
              icon: const Icon(Icons.share_rounded, size: 16),
              label: const Text(
                'Kirim WA',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                final encoded = Uri.encodeComponent(
                  'Rekap Penjualan Apotek:\n\n$csvData',
                );
                final uri = Uri.parse('https://wa.me/?text=$encoded');
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _emeraldDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              icon: const Icon(Icons.download_rounded, size: 17),
              label: const Text(
                'Download .CSV',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                await _downloadCsvFile(csvData);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'File laporan CSV berhasil diunduh!',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    backgroundColor: _emeraldDark,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
