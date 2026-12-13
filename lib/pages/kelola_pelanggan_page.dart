import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../helpers/database_helper.dart';
import '../models/pelanggan.dart';

// Kelola data pelanggan (member), lokasi GPS, reverse geocoding alamat, navigasi & WhatsApp
class KelolaPelangganPage extends StatefulWidget {
  const KelolaPelangganPage({super.key});

  @override
  State<KelolaPelangganPage> createState() => _KelolaPelangganPageState();
}

class _KelolaPelangganPageState extends State<KelolaPelangganPage> {
  static const _bgLight = Color(0xFFF8FAFC);
  static const _surfaceWhite = Color(0xFFFFFFFF);
  static const _emeraldDark = Color(0xFF064E3B);
  static const _tealAccent = Color(0xFF0D9488);
  static const _mintSoft = Color(0xFFCCFBF1);
  static const _borderSoft = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF64748B);
  static const _dangerColor = Color(0xFFBE123C);

  late Future<List<Pelanggan>> _future;
  final _cariCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _cariCtrl.dispose();
    super.dispose();
  }

  void _muat() {
    setState(() {
      final kw = _cariCtrl.text.trim();
      _future = kw.isEmpty
          ? DatabaseHelper.instance.getAllPelanggan()
          : DatabaseHelper.instance.searchPelanggan(kw);
    });
  }

  void _pesan(String teks, {Color? warna}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          teks,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: warna ?? _emeraldDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // Mengambil koordinat GPS perangkat (null jika izin/GPS tidak tersedia)
  Future<Position?> _ambilLokasi() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }
      if (izin == LocationPermission.denied ||
          izin == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition();
    } catch (_) {
      return null;
    }
  }

  // Reverse Geocoding: ubah (lat, lng) menjadi nama jalan/tempat dari OpenStreetMap Nominatim
  Future<String?> _cariAlamatDariKoordinat(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng&accept-language=id',
      );

      if (kIsWeb) {
        // Pada Flutter Web (Chrome), pakai fetch / HttpRequest bawaan dart:html atau Uri data via network
        final client = HttpClient();
        final req = await client.getUrl(uri);
        final res = await req.close();
        final body = await res.transform(utf8.decoder).join();
        client.close();
        final data = jsonDecode(body) as Map<String, dynamic>;
        return data['display_name']?.toString();
      } else {
        final client = HttpClient();
        final req = await client.getUrl(uri);
        req.headers.set('User-Agent', 'KasirApotekKelompok5/1.0');
        final res = await req.close();
        final body = await res.transform(utf8.decoder).join();
        client.close();
        final data = jsonDecode(body) as Map<String, dynamic>;
        return data['display_name']?.toString();
      }
    } catch (_) {
      return null;
    }
  }

  // Ekstrak nama tempat jika user menempel URL Google Maps berbentuk /maps/place/Nama+Tempat/
  String? _ekstrakNamaTempatDariUrl(String teks) {
    final match = RegExp(r'/maps/place/([^/@?]+)').firstMatch(teks);
    if (match != null && match.group(1) != null) {
      return Uri.decodeComponent(match.group(1)!.replaceAll('+', ' ')).trim();
    }
    return null;
  }

  // Parse koordinat dari berbagai format:
  // 1. Desimal: "-3.3176932, 114.6448536"
  // 2. Link Google Maps: ".../@-3.3176932,114.6448536..." atau ".../-3.3176932,114.6448536..."
  // 3. DMS: 3°11'00.6"S 114°31'55.8"E
  ({double lat, double lng})? _parseKoordinat(String raw) {
    final teks = raw.trim();
    if (teks.isEmpty) return null;

    // Cek format DMS: 3°11'00.6"S 114°31'55.8"E
    final dmsRegex = RegExp(
      r'''(\d+)[°\s]+(\d+)['′\s]+([\d.]+)["″\s]*([NSns])[,\s]+(\d+)[°\s]+(\d+)['′\s]+([\d.]+)["″\s]*([EWew])''',
    );
    final dmsMatch = dmsRegex.firstMatch(teks);
    if (dmsMatch != null) {
      double dmsToDec(String d, String m, String s, String dir) {
        final val =
            double.parse(d) +
            (double.parse(m) / 60.0) +
            (double.parse(s) / 3600.0);
        return (dir.toUpperCase() == 'S' || dir.toUpperCase() == 'W')
            ? -val
            : val;
      }

      final lat = dmsToDec(
        dmsMatch.group(1)!,
        dmsMatch.group(2)!,
        dmsMatch.group(3)!,
        dmsMatch.group(4)!,
      );
      final lng = dmsToDec(
        dmsMatch.group(5)!,
        dmsMatch.group(6)!,
        dmsMatch.group(7)!,
        dmsMatch.group(8)!,
      );
      return (lat: lat, lng: lng);
    }

    // Cek format URL / desimal: cari pasangan angka (-90..90, -180..180)
    // Prioritaskan pola @lat,lng atau /lat,lng jika berupa link Google Maps
    final atMatch = RegExp(r'@(-?\d+\.\d+),\s*(-?\d+\.\d+)').firstMatch(teks);
    if (atMatch != null) {
      final lat = double.tryParse(atMatch.group(1)!);
      final lng = double.tryParse(atMatch.group(2)!);
      if (lat != null && lng != null) return (lat: lat, lng: lng);
    }

    final decMatch = RegExp(r'(-?\d+\.\d+)\s*,\s*(-?\d+\.\d+)')
        .firstMatch(teks);
    if (decMatch != null) {
      final lat = double.tryParse(decMatch.group(1)!);
      final lng = double.tryParse(decMatch.group(2)!);
      if (lat != null &&
          lng != null &&
          lat >= -90 &&
          lat <= 90 &&
          lng >= -180 &&
          lng <= 180) {
        return (lat: lat, lng: lng);
      }
    }

    return null;
  }

  String? _wajib(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  InputDecoration _dekorasiForm(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: _textMuted, fontSize: 13),
      floatingLabelStyle: const TextStyle(
        color: _emeraldDark,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: const TextStyle(color: _textMuted, fontSize: 12),
      prefixIcon: Icon(icon, color: _tealAccent, size: 20),
      filled: true,
      fillColor: _bgLight,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _tealAccent, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _dangerColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _dangerColor, width: 1.6),
      ),
    );
  }

  Future<void> _form([Pelanggan? p]) async {
    final nama = TextEditingController(text: p?.namaPelanggan ?? '');
    final wa = TextEditingController(text: p?.nomorWa ?? '');
    final alamat = TextEditingController(text: p?.alamat ?? '');
    final koordinatCtrl = TextEditingController(
      text: (p?.latitude != null && p?.longitude != null)
          ? '${p!.latitude!.toStringAsFixed(6)}, ${p.longitude!.toStringAsFixed(6)}'
          : '',
    );

    double? lat = p?.latitude;
    double? lng = p?.longitude;
    var mengambilGps = false;
    var mencariAlamat = false;
    final formKey = GlobalKey<FormState>();

    Future<void> isiAlamatOtomatis(
      BuildContext ctx,
      void Function(void Function()) setD,
      double targetLat,
      double targetLng, {
      String? namaDariUrl,
    }) async {
      setD(() => mencariAlamat = true);
      final hasilAlamat = await _cariAlamatDariKoordinat(targetLat, targetLng);
      if (!ctx.mounted) return;
      setD(() {
        mencariAlamat = false;
        if (hasilAlamat != null && hasilAlamat.trim().isNotEmpty) {
          alamat.text = hasilAlamat.trim();
        } else if (namaDariUrl != null && namaDariUrl.isNotEmpty) {
          alamat.text = namaDariUrl;
        }
      });
    }

    final simpan = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: _surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            p == null ? 'Tambah Pelanggan' : 'Ubah Pelanggan',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16.5,
              color: _textPrimary,
            ),
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nama,
                      style: const TextStyle(color: _textPrimary),
                      decoration: _dekorasiForm(
                        'Nama pelanggan',
                        Icons.person_outline_rounded,
                      ),
                      validator: _wajib,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: wa,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: _textPrimary),
                      decoration: _dekorasiForm(
                        'Nomor WhatsApp',
                        Icons.phone_rounded,
                      ),
                      validator: _wajib,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: alamat,
                      maxLines: 3,
                      style: const TextStyle(color: _textPrimary, fontSize: 13),
                      decoration: _dekorasiForm(
                        mencariAlamat
                            ? 'Mencari nama alamat dari Maps...'
                            : 'Alamat',
                        Icons.location_on_outlined,
                        hint: 'Otomatis terisi saat tempel koordinat/link Maps',
                      ),
                      validator: _wajib,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: koordinatCtrl,
                      style: const TextStyle(color: _textPrimary, fontSize: 13),
                      decoration: _dekorasiForm(
                        'Koordinat / Link Maps (opsional)',
                        Icons.pin_drop_outlined,
                        hint: 'Gunakan "lat, lng", DMS, atau link Google Maps',
                      ),
                      onChanged: (val) async {
                        final parsed = _parseKoordinat(val);
                        if (parsed != null) {
                          lat = parsed.lat;
                          lng = parsed.lng;
                          final namaUrl = _ekstrakNamaTempatDariUrl(val);
                          await isiAlamatOtomatis(
                            ctx,
                            setD,
                            parsed.lat,
                            parsed.lng,
                            namaDariUrl: namaUrl,
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    // Tombol Ambil GPS & Buka Maps
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _emeraldDark,
                              side: const BorderSide(color: _tealAccent),
                              backgroundColor: _mintSoft.withValues(
                                alpha: 0.35,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: mengambilGps
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _tealAccent,
                                    ),
                                  )
                                : const Icon(
                                    Icons.my_location_rounded,
                                    size: 17,
                                  ),
                            label: const Text(
                              'Ambil GPS',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: mengambilGps
                                ? null
                                : () async {
                                    setD(() => mengambilGps = true);
                                    final pos = await _ambilLokasi();
                                    if (!ctx.mounted) return;
                                    setD(() {
                                      mengambilGps = false;
                                      if (pos != null) {
                                        lat = pos.latitude;
                                        lng = pos.longitude;
                                        koordinatCtrl.text =
                                            '${lat!.toStringAsFixed(6)}, ${lng!.toStringAsFixed(6)}';
                                      }
                                    });
                                    if (pos != null) {
                                      await isiAlamatOtomatis(
                                        ctx,
                                        setD,
                                        pos.latitude,
                                        pos.longitude,
                                      );
                                    } else {
                                      _pesan(
                                        'GPS tidak aktif. Buka Maps lalu salin koordinat/link-nya.',
                                        warna: const Color(0xFFB45309),
                                      );
                                    }
                                  },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _emeraldDark,
                              side: const BorderSide(color: _borderSoft),
                              backgroundColor: _bgLight,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: const Icon(Icons.map_outlined, size: 17),
                            label: const Text(
                              'Buka Maps',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () async {
                              final q = alamat.text.trim().isNotEmpty
                                  ? Uri.encodeComponent(alamat.text.trim())
                                  : '';
                              final uri = Uri.parse(
                                q.isNotEmpty
                                    ? 'https://www.google.com/maps/search/?api=1&query=$q'
                                    : 'https://www.google.com/maps',
                              );
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Tombol Tempel Koordinat / Link Maps + Otomatis Isi Alamat
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _emeraldDark,
                          side: const BorderSide(color: _borderSoft),
                          backgroundColor: _surfaceWhite,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        icon: mencariAlamat
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _tealAccent,
                                ),
                              )
                            : const Icon(
                                Icons.content_paste_go_rounded,
                                size: 17,
                              ),
                        label: Text(
                          mencariAlamat
                              ? 'Mengambil Nama Alamat...'
                              : 'Tempel Koordinat & Isi Alamat',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: mencariAlamat
                            ? null
                            : () async {
                                final clip = await Clipboard.getData(
                                  'text/plain',
                                );
                                final teks = clip?.text?.trim() ?? '';
                                if (teks.isEmpty) {
                                  _pesan(
                                    'Clipboard kosong. Salin koordinat atau link di Google Maps dulu.',
                                    warna: const Color(0xFFB45309),
                                  );
                                  return;
                                }

                                final parsed = _parseKoordinat(teks);
                                final namaUrl = _ekstrakNamaTempatDariUrl(teks);

                                if (parsed != null) {
                                  if (!ctx.mounted) return;
                                  setD(() {
                                    lat = parsed.lat;
                                    lng = parsed.lng;
                                    koordinatCtrl.text =
                                        '${lat!.toStringAsFixed(6)}, ${lng!.toStringAsFixed(6)}';
                                  });
                                  await isiAlamatOtomatis(
                                    ctx,
                                    setD,
                                    parsed.lat,
                                    parsed.lng,
                                    namaDariUrl: namaUrl,
                                  );
                                  _pesan(
                                    'Koordinat & nama alamat dari Maps berhasil diisi!',
                                  );
                                } else {
                                  // Jika teks yang ditempel berupa nama jalan/alamat biasa
                                  if (!ctx.mounted) return;
                                  setD(() {
                                    koordinatCtrl.text = teks;
                                    if (alamat.text.trim().isEmpty) {
                                      alamat.text = namaUrl ?? teks;
                                    }
                                  });
                                  _pesan(
                                    'Format koordinat angka tidak ditemukan, teks ditempel sebagai alamat.',
                                    warna: const Color(0xFFB45309),
                                  );
                                }
                              },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal', style: TextStyle(color: _textMuted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _emeraldDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              onPressed: () {
                if (formKey.currentState?.validate() == true) {
                  Navigator.of(ctx).pop(true);
                }
              },
              child: const Text(
                'Simpan',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );

    if (simpan != true || !mounted) return;

    final data = Pelanggan(
      id: p?.id,
      kodePelanggan:
          p?.kodePelanggan ??
          'CUST-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      namaPelanggan: nama.text.trim(),
      nomorWa: wa.text.trim(),
      alamat: alamat.text.trim(),
      latitude: lat,
      longitude: lng,
      createdAt: p?.createdAt ?? DateTime.now().toIso8601String(),
    );

    try {
      if (p == null) {
        await DatabaseHelper.instance.insertPelanggan(data);
      } else {
        await DatabaseHelper.instance.updatePelanggan(data);
      }
      if (!mounted) return;
      _muat();
      _pesan('Data pelanggan "${data.namaPelanggan}" berhasil disimpan!');
    } catch (e) {
      _pesan('Gagal menyimpan: $e', warna: _dangerColor);
    }
  }

  Future<void> _hapus(Pelanggan p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus pelanggan?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _textPrimary),
        ),
        content: Text(
          '${p.namaPelanggan} akan dihapus dari daftar.',
          style: const TextStyle(color: _textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal', style: TextStyle(color: _textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _dangerColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await DatabaseHelper.instance.deletePelanggan(p.id!);
    _muat();
  }

  Future<void> _bukaNavigasi(Pelanggan p) async {
    if (!p.punyaLokasi) {
      _pesan(
        'Pelanggan ini belum punya koordinat GPS. Klik Ubah lalu tempel koordinat Maps.',
        warna: const Color(0xFFB45309),
      );
      return;
    }
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${p.latitude},${p.longitude}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _chatWa(Pelanggan p) async {
    var nomor = p.nomorWa.replaceAll(RegExp(r'[^0-9]'), '');
    if (nomor.startsWith('0')) nomor = '62${nomor.substring(1)}';
    final uri = Uri.parse('https://wa.me/$nomor');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _surfaceWhite,
        surfaceTintColor: _surfaceWhite,
        foregroundColor: _emeraldDark,
        title: const Text(
          'Data Pelanggan & Lokasi GPS',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: _textPrimary,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _borderSoft),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        backgroundColor: _emeraldDark,
        foregroundColor: Colors.white,
        elevation: 3,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text(
          'Tambah Pelanggan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _cariCtrl,
              onChanged: (_) => _muat(),
              style: const TextStyle(color: _textPrimary, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'Cari nama, nomor WA, atau kode',
                hintStyle: const TextStyle(color: _textMuted, fontSize: 13),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _tealAccent,
                ),
                filled: true,
                fillColor: _surfaceWhite,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _borderSoft),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _tealAccent, width: 1.6),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Pelanggan>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: _tealAccent),
                  );
                }
                final daftar = snapshot.data ?? [];
                if (daftar.isEmpty) {
                  return const Center(
                    child: Text(
                      'Pelanggan tidak ditemukan',
                      style: TextStyle(
                        color: _textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  itemCount: daftar.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final p = daftar[i];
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
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: p.punyaLokasi ? _mintSoft : _bgLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.punyaLokasi
                                  ? _tealAccent.withValues(alpha: 0.35)
                                  : _borderSoft,
                            ),
                          ),
                          child: Icon(
                            p.punyaLokasi
                                ? Icons.location_on_rounded
                                : Icons.location_off_outlined,
                            color: p.punyaLokasi ? _emeraldDark : _textMuted,
                          ),
                        ),
                        title: Text(
                          p.namaPelanggan,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${p.kodePelanggan} • ${p.nomorWa}\n${p.alamat}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textMuted,
                            height: 1.35,
                          ),
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          color: _surfaceWhite,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: _borderSoft),
                          ),
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            color: _textMuted,
                          ),
                          onSelected: (v) {
                            if (v == 'nav') _bukaNavigasi(p);
                            if (v == 'wa') _chatWa(p);
                            if (v == 'edit') _form(p);
                            if (v == 'hapus') _hapus(p);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'nav',
                              child: Text('Navigasi Google Maps'),
                            ),
                            PopupMenuItem(
                              value: 'wa',
                              child: Text('Chat WhatsApp'),
                            ),
                            PopupMenuItem(value: 'edit', child: Text('Ubah')),
                            PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
