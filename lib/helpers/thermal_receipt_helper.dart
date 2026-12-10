// Helper: render foto obat (Base64/URL), struk thermal 58mm (32 karakter),
// dan ekspor laporan CSV untuk Kasir Apotek
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/transaksi.dart';

class ThermalReceiptHelper {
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
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(
        Icons.medication_outlined,
        size: 36,
        color: Colors.grey,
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
  static Future<Map<String, String>> loadProfilToko() async {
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
    required Map<String, String> profilToko,
  }) {
    final sb = StringBuffer();
    final namaToko = profilToko['nama_toko'] ?? 'Apotek';
    final alamatToko = profilToko['alamat_toko'] ?? 'Banjarmasin';
    final noWa = profilToko['no_wa'] ?? '';
    final apoteker = profilToko['nama_apoteker'] ?? '';
    final sipa = profilToko['no_sipa'] ?? '';
    final footerStruk = profilToko['footer_struk'] ?? 'Terima kasih!';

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
          backgroundColor: const Color(0xFFF8FAFC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.print_outlined, color: Color(0xFF0F766E)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Struk Thermal 58mm',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F766E),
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SelectableText(
                      teksStruk,
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 11.5,
                        height: 1.35,
                        color: Color(0xFF0F172A),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Format monospaced 32 kolom untuk printer thermal 58mm.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Salin', style: TextStyle(fontSize: 12)),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: teksStruk));
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Teks struk berhasil disalin!'),
                    backgroundColor: Color(0xFF0F766E),
                  ),
                );
              },
            ),
            TextButton.icon(
              icon: const Icon(
                Icons.chat_outlined,
                size: 16,
                color: Colors.green,
              ),
              label: const Text(
                'Kirim WA',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onPressed: () async {
                final encoded = Uri.encodeComponent('```\n$teksStruk\n```');
                final waUri = Uri.parse('https://wa.me/?text=$encoded');
                await launchUrl(waUri, mode: LaunchMode.externalApplication);
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              icon: const Icon(Icons.bluetooth_connected, size: 16),
              label: const Text(
                'Cetak 58mm',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Mengirim struk ${transaksi.nomorFaktur} ke printer thermal 58mm...',
                    ),
                    backgroundColor: Colors.green.shade700,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  // ===== 6. DIALOG EKSPOR REKAP PENJUALAN CSV =====
  static Future<void> showCsvExportDialog(
    BuildContext context, {
    required List<Transaksi> listTransaksi,
  }) async {
    final csvData = generateCsvReport(listTransaksi);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.table_view, color: Color(0xFF0F766E)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ekspor Rekap Penjualan (CSV)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F766E),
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
                  'Total ${listTransaksi.length} faktur siap diekspor ke Excel / Google Sheets:',
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SelectableText(
                    csvData,
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 10.5,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            TextButton.icon(
              icon: const Icon(Icons.share, size: 16, color: Colors.green),
              label: const Text(
                'Kirim WA Owner',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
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
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Salin CSV'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csvData));
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Data CSV disalin! Tempel langsung di Excel / Google Sheets.',
                    ),
                    backgroundColor: Color(0xFF0F766E),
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
