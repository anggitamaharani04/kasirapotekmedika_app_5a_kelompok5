import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/database_helper.dart';
import '../models/karyawan.dart';

// Kelola data karyawan & pilih kasir yang bertugas (dengan verifikasi PIN)
class KelolaKaryawanPage extends StatefulWidget {
  const KelolaKaryawanPage({super.key});

  @override
  State<KelolaKaryawanPage> createState() => _KelolaKaryawanPageState();
}

class _KelolaKaryawanPageState extends State<KelolaKaryawanPage> {
  static const _perans = ['Kasir', 'Apoteker', 'Manajer'];

  late Future<List<Karyawan>> _future;
  int? _aktifId;

  @override
  void initState() {
    super.initState();
    _future = DatabaseHelper.instance.getAllKaryawan();
    _muatAktif();
  }

  void _muat() {
    if (!mounted) return;
    setState(() {
      _future = DatabaseHelper.instance.getAllKaryawan();
    });
  }

  Future<void> _muatAktif() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _aktifId = prefs.getInt('id_kasir_aktif');
    });
  }

  void _pesan(String teks, {Color? warna}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(teks), backgroundColor: warna));
  }

  // Minta PIN sebelum karyawan dijadikan kasir aktif
  Future<bool> _verifikasiPin(Karyawan k) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('PIN ${k.namaKaryawan}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Masukkan PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text == k.pin),
            child: const Text('Masuk'),
          ),
        ],
      ),
    );
    if (ok == false) {
      _pesan('PIN salah atau dibatalkan', warna: Colors.red);
    }
    return ok == true;
  }

  Future<void> _jadikanAktif(Karyawan k) async {
    if (!await _verifikasiPin(k)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('id_kasir_aktif', k.id!);
    await prefs.setString('nama_kasir_aktif', k.namaKaryawan);
    await prefs.setInt('active_cashier_id', k.id!);
    await prefs.setString('active_cashier_name', k.namaKaryawan);
    if (!mounted) return;
    setState(() {
      _aktifId = k.id;
    });
    _pesan('${k.namaKaryawan} sekarang bertugas sebagai kasir');
  }

  Future<void> _form([Karyawan? k]) async {
    final nama = TextEditingController(text: k?.namaKaryawan ?? '');
    final pin = TextEditingController(text: k?.pin ?? '');
    var peran = _perans.contains(k?.peran) ? k!.peran : _perans.first;
    final formKey = GlobalKey<FormState>();

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(k == null ? 'Tambah Karyawan' : 'Ubah Karyawan'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nama,
                    decoration: const InputDecoration(
                      labelText: 'Nama karyawan',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  TextFormField(
                    controller: pin,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'PIN (4-6 angka)',
                    ),
                    validator: (v) =>
                        (v == null || v.length < 4) ? 'Minimal 4 angka' : null,
                  ),
                  DropdownButtonFormField<String>(
                    value: peran,
                    decoration: const InputDecoration(labelText: 'Peran'),
                    items: _perans
                        .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                        .toList(),
                    onChanged: (v) {
                      setD(() {
                        peran = v ?? peran;
                      });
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

    if (simpan != true) return;

    final data = Karyawan(
      id: k?.id,
      namaKaryawan: nama.text.trim(),
      pin: pin.text.trim(),
      peran: peran,
    );

    if (k == null) {
      await DatabaseHelper.instance.insertKaryawan(data);
    } else {
      await DatabaseHelper.instance.updateKaryawan(data);
    }
    _muat();
  }

  Future<void> _hapus(Karyawan k, int jumlahKaryawan) async {
    if (k.id == _aktifId) {
      _pesan(
        'Karyawan yang sedang bertugas tidak bisa dihapus',
        warna: Colors.orange.shade800,
      );
      return;
    }
    if (jumlahKaryawan <= 1) {
      _pesan('Minimal harus ada satu karyawan', warna: Colors.orange.shade800);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus karyawan?'),
        content: Text('${k.namaKaryawan} akan dihapus dari daftar.'),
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
    await DatabaseHelper.instance.deleteKaryawan(k.id!);
    _muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: const Text('Kelola Karyawan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah Karyawan'),
      ),
      body: FutureBuilder<List<Karyawan>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final daftar = snapshot.data ?? [];
          if (daftar.isEmpty) {
            return const Center(child: Text('Belum ada karyawan'));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: daftar.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final k = daftar[i];
              final aktif = k.id == _aktifId;
              return Card(
                elevation: 1,
                color: Colors.white,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: aktif
                        ? Colors.green.shade100
                        : const Color(0xFF1E3A8A).withValues(alpha: 0.1),
                    child: Icon(
                      aktif ? Icons.check_circle : Icons.badge_outlined,
                      color: aktif ? Colors.green : const Color(0xFF1E3A8A),
                    ),
                  ),
                  title: Text(
                    k.namaKaryawan,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(aktif ? '${k.peran} • Bertugas' : k.peran),
                  onTap: () => _jadikanAktif(k),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _form(k),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () => _hapus(k, daftar.length),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
