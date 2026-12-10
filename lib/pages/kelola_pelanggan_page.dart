import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../helpers/database_helper.dart';
import '../models/pelanggan.dart';

// Kelola data pelanggan (member), lokasi GPS, navigasi, dan chat WhatsApp
class KelolaPelangganPage extends StatefulWidget {
  const KelolaPelangganPage({super.key});

  @override
  State<KelolaPelangganPage> createState() => _KelolaPelangganPageState();
}

class _KelolaPelangganPageState extends State<KelolaPelangganPage> {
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
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(teks), backgroundColor: warna));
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

  String? _wajib(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;

  Future<void> _form([Pelanggan? p]) async {
    final nama = TextEditingController(text: p?.namaPelanggan ?? '');
    final wa = TextEditingController(text: p?.nomorWa ?? '');
    final alamat = TextEditingController(text: p?.alamat ?? '');
    double? lat = p?.latitude;
    double? lng = p?.longitude;
    var mengambil = false;
    final formKey = GlobalKey<FormState>();

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(p == null ? 'Tambah Pelanggan' : 'Ubah Pelanggan'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nama,
                    decoration: const InputDecoration(
                      labelText: 'Nama pelanggan',
                    ),
                    validator: _wajib,
                  ),
                  TextFormField(
                    controller: wa,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor WhatsApp',
                    ),
                    validator: _wajib,
                  ),
                  TextFormField(
                    controller: alamat,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Alamat'),
                    validator: _wajib,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: mengambil
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location, size: 18),
                    label: Text(
                      lat == null
                          ? 'Ambil lokasi GPS'
                          : 'Lokasi: ${lat!.toStringAsFixed(5)}, ${lng!.toStringAsFixed(5)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: mengambil
                        ? null
                        : () async {
                            setD(() => mengambil = true);
                            final pos = await _ambilLokasi();
                            setD(() {
                              mengambil = false;
                              if (pos != null) {
                                lat = pos.latitude;
                                lng = pos.longitude;
                              }
                            });
                            if (pos == null) {
                              _pesan(
                                'Lokasi tidak tersedia. Aktifkan GPS dan izinkan akses lokasi.',
                                warna: Colors.orange.shade800,
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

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
    nama.dispose();
    wa.dispose();
    alamat.dispose();
    if (simpan != true) return;

    try {
      if (p == null) {
        await DatabaseHelper.instance.insertPelanggan(data);
      } else {
        await DatabaseHelper.instance.updatePelanggan(data);
      }
      _muat();
    } catch (e) {
      _pesan('Gagal menyimpan: $e', warna: Colors.red);
    }
  }

  Future<void> _hapus(Pelanggan p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus pelanggan?'),
        content: Text('${p.namaPelanggan} akan dihapus dari daftar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await DatabaseHelper.instance.deletePelanggan(p.id!);
    _muat();
  }

  Future<void> _bukaNavigasi(Pelanggan p) async {
    if (!p.punyaLokasi) {
      _pesan(
        'Pelanggan ini belum punya lokasi GPS',
        warna: Colors.orange.shade800,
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: const Text('Data Pelanggan & Lokasi GPS')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah Pelanggan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _cariCtrl,
              onChanged: (_) => _muat(),
              decoration: InputDecoration(
                hintText: 'Cari nama, nomor WA, atau kode',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Pelanggan>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final daftar = snapshot.data ?? [];
                if (daftar.isEmpty) {
                  return const Center(child: Text('Pelanggan tidak ditemukan'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  itemCount: daftar.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final p = daftar[i];
                    return Card(
                      elevation: 1,
                      color: Colors.white,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF0D9488)
                              .withValues(alpha: 0.12),
                          child: Icon(
                            p.punyaLokasi
                                ? Icons.location_on
                                : Icons.location_off_outlined,
                            color: const Color(0xFF0D9488),
                          ),
                        ),
                        title: Text(
                          p.namaPelanggan,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${p.kodePelanggan} • ${p.nomorWa}\n${p.alamat}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'nav') _bukaNavigasi(p);
                            if (v == 'wa') _chatWa(p);
                            if (v == 'edit') _form(p);
                            if (v == 'hapus') _hapus(p);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'nav',
                              child: Text('Navigasi ke lokasi'),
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
