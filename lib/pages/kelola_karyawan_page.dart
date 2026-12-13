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
  static const _bgLight = Color(0xFFF8FAFC);
  static const _surfaceWhite = Color(0xFFFFFFFF);
  static const _emeraldDark = Color(0xFF064E3B);
  static const _tealAccent = Color(0xFF0D9488);
  static const _mintSoft = Color(0xFFCCFBF1);
  static const _borderSoft = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF64748B);
  static const _dangerColor = Color(0xFFBE123C);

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

  InputDecoration _dekorasiForm(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _textMuted, fontSize: 13),
      floatingLabelStyle: const TextStyle(
        color: _emeraldDark,
        fontWeight: FontWeight.w700,
      ),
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

  // Minta PIN sebelum karyawan dijadikan kasir aktif
  Future<bool> _verifikasiPin(Karyawan k) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'PIN ${k.namaKaryawan}',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16.5,
            color: _textPrimary,
          ),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: _textPrimary),
          decoration: _dekorasiForm('Masukkan PIN', Icons.lock_outline_rounded),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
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
            onPressed: () => Navigator.pop(ctx, ctrl.text == k.pin),
            child: const Text(
              'Masuk',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (ok == false) {
      _pesan('PIN salah atau dibatalkan', warna: _dangerColor);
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
          backgroundColor: _surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            k == null ? 'Tambah Karyawan' : 'Ubah Karyawan',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16.5,
              color: _textPrimary,
            ),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nama,
                    style: const TextStyle(color: _textPrimary),
                    decoration: _dekorasiForm(
                      'Nama karyawan',
                      Icons.person_outline_rounded,
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pin,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    style: const TextStyle(color: _textPrimary),
                    decoration: _dekorasiForm(
                      'PIN (4-6 angka)',
                      Icons.pin_outlined,
                    ),
                    validator: (v) =>
                        (v == null || v.length < 4) ? 'Minimal 4 angka' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: peran,
                    dropdownColor: _surfaceWhite,
                    decoration: _dekorasiForm(
                      'Peran',
                      Icons.work_outline_rounded,
                    ),
                    items: _perans
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text(
                              p,
                              style: const TextStyle(color: _textPrimary),
                            ),
                          ),
                        )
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
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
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
        warna: const Color(0xFFB45309),
      );
      return;
    }
    if (jumlahKaryawan <= 1) {
      _pesan('Minimal harus ada satu karyawan', warna: const Color(0xFFB45309));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus karyawan?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _textPrimary),
        ),
        content: Text(
          '${k.namaKaryawan} akan dihapus dari daftar.',
          style: const TextStyle(color: _textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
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
      backgroundColor: _bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _surfaceWhite,
        surfaceTintColor: _surfaceWhite,
        foregroundColor: _emeraldDark,
        title: const Text(
          'Kelola Karyawan',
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
          'Tambah Karyawan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<List<Karyawan>>(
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
                'Belum ada karyawan',
                style: TextStyle(
                  color: _textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: daftar.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final k = daftar[i];
              final aktif = k.id == _aktifId;
              return Container(
                decoration: BoxDecoration(
                  color: _surfaceWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: aktif ? _tealAccent : _borderSoft,
                    width: aktif ? 1.6 : 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _emeraldDark.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Material(
                  type: MaterialType.transparency,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: aktif ? _mintSoft : _bgLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: aktif
                              ? _tealAccent.withValues(alpha: 0.4)
                              : _borderSoft,
                        ),
                      ),
                      child: Icon(
                        aktif
                            ? Icons.check_circle_rounded
                            : Icons.badge_outlined,
                        color: aktif ? _emeraldDark : _tealAccent,
                      ),
                    ),
                    title: Text(
                      k.namaKaryawan,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _textPrimary,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      aktif ? '${k.peran} • Bertugas' : k.peran,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                        color: aktif ? _emeraldDark : _textMuted,
                      ),
                    ),
                    onTap: () => _jadikanAktif(k),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: _emeraldDark,
                          ),
                          onPressed: () => _form(k),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: _dangerColor,
                          ),
                          onPressed: () => _hapus(k, daftar.length),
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
    );
  }
}
