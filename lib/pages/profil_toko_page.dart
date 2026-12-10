import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'kelola_karyawan_page.dart';
import 'kelola_pelanggan_page.dart';

// Halaman Profil Apotek & Pengaturan Struk
// Tema: Sunset Neon Palette (Responsif HP & Laptop)
class ProfilTokoPage extends StatefulWidget {
  const ProfilTokoPage({super.key});

  @override
  State<ProfilTokoPage> createState() => _ProfilTokoPageState();
}

class _ProfilTokoPageState extends State<ProfilTokoPage> {
  static const _vicePink = Color(0xFFFF2A85);
  static const _viceOrange = Color(0xFFFF7B54);
  static const _vicePurple = Color(0xFF4C1D95);
  static const _viceNight = Color(0xFF1E1B4B);
  static const _viceCyan = Color(0xFF06B6D4);
  static const _warnaLatar = Color(0xFFFDF8FF);

  final _namaTokoController = TextEditingController();
  final _alamatController = TextEditingController();
  final _noWaController = TextEditingController();
  final _apotekerController = TextEditingController();
  final _sipaController = TextEditingController();
  final _footerController = TextEditingController();

  bool _sedangMenyimpan = false;
  String _activeCashierName = 'Anggita';

  @override
  void initState() {
    super.initState();
    _muatProfilToko();
  }

  @override
  void dispose() {
    _namaTokoController.dispose();
    _alamatController.dispose();
    _noWaController.dispose();
    _apotekerController.dispose();
    _sipaController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  Future<void> _muatProfilToko() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _namaTokoController.text =
          prefs.getString('nama_toko') ?? 'Apotek Medika';
      _alamatController.text =
          prefs.getString('alamat_toko') ??
          'Jl. Brigjend H. Hasan Basry, Banjarmasin';
      _noWaController.text = prefs.getString('no_wa') ?? '081234567890';
      _apotekerController.text =
          prefs.getString('nama_apoteker') ?? 'apt. Anggita, S.Farm';
      _sipaController.text =
          prefs.getString('no_sipa') ?? 'SIPA-2026/001/MEDIKA';
      _footerController.text = prefs.getString('footer_struk') ?? 'Semoga lekas sembuh. Obat yang sudah dibeli tidak dapat dikembalikan.';
      _activeCashierName =
          prefs.getString('nama_kasir_aktif') ??
          prefs.getString('active_cashier_name') ??
          'Anggita';
    });
  }

  Future<void> _simpanProfilToko() async {
    setState(() => _sedangMenyimpan = true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nama_toko', _namaTokoController.text.trim());
    await prefs.setString('alamat_toko', _alamatController.text.trim());
    await prefs.setString('no_wa', _noWaController.text.trim());
    await prefs.setString('nama_apoteker', _apotekerController.text.trim());
    await prefs.setString('no_sipa', _sipaController.text.trim());
    await prefs.setString('footer_struk', _footerController.text.trim());

    if (!mounted) return;
    setState(() => _sedangMenyimpan = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Text(
              'Identitas apotek & struk berhasil disimpan!',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        backgroundColor: _viceNight,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  InputDecoration _dekorasi(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(
        color: Color(0xFF7E699A),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(fontSize: 12, color: Color(0xFFA78BFA)),
      prefixIcon: Icon(icon, color: _vicePurple, size: 20),
      filled: true,
      fillColor: const Color(0xFFFAF5FF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFE9D5FF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _vicePink, width: 1.6),
      ),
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
                Icons.local_pharmacy_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profil & Pengaturan',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: _viceNight,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Kelola shift kasir, pasien & info struk',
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
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Kartu Kasir Bertugas
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_viceNight, _vicePurple, _vicePink],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _vicePink.withValues(alpha: 0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: const Icon(
                          Icons.badge_rounded,
                          color: Color(0xFFFDE047),
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'KASIR AKTIF SHIFT INI',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _activeCashierName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16.5,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const KelolaKaryawanPage(),
                            ),
                          );
                          _muatProfilToko();
                        },
                        icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                        label: const Text(
                          'Kelola',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 2. Menu Data Pasien & Lokasi GPS
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFF3E8FF)),
                    boxShadow: [
                      BoxShadow(
                        color: _vicePurple.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_viceCyan, _vicePurple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.people_alt_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    title: const Text(
                      'Data Pasien & Lokasi GPS',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: _viceNight,
                      ),
                    ),
                    subtitle: const Text(
                      'Kelola daftar pasien dan navigasi rute antar obat',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF7E699A),
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.chevron_right_rounded,
                        color: _vicePurple,
                        size: 20,
                      ),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const KelolaPelangganPage(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 22),

                // 3. Judul Bagian Identitas Apotek & Struk
                const Row(
                  children: [
                    Icon(Icons.storefront_rounded, color: _vicePink, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Identitas Apotek & Header Struk',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: _viceNight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Panel Formulir Identitas Apotek
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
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
                    children: [
                      TextFormField(
                        controller: _namaTokoController,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: _viceNight,
                        ),
                        decoration: _dekorasi(
                          'Nama Apotek',
                          Icons.local_pharmacy_rounded,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _alamatController,
                        maxLines: 2,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: _viceNight,
                        ),
                        decoration: _dekorasi(
                          'Alamat Apotek',
                          Icons.location_on_rounded,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _noWaController,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: _viceNight,
                        ),
                        decoration: _dekorasi(
                          'Nomor Telepon / WhatsApp',
                          Icons.phone_rounded,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _apotekerController,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: _viceNight,
                        ),
                        decoration: _dekorasi(
                          'Apoteker Penanggung Jawab',
                          Icons.medical_services_rounded,
                          hint: 'Contoh: apt. Nama Lengkap, S.Farm',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _sipaController,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: _viceNight,
                        ),
                        decoration: _dekorasi(
                          'Nomor SIPA',
                          Icons.verified_rounded,
                          hint: 'Surat Izin Praktik Apoteker',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _footerController,
                        maxLines: 2,
                        style: const TextStyle(fontSize: 13, color: _viceNight),
                        decoration: _dekorasi(
                          'Catatan Kaki Struk',
                          Icons.receipt_long_rounded,
                          hint: 'Contoh: Semoga lekas sembuh',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Tombol Simpan Gradien Sunset
                Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_vicePink, _viceOrange],
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: _vicePink.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _sedangMenyimpan ? null : _simpanProfilToko,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    icon: _sedangMenyimpan
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.2,
                            ),
                          )
                        : const Icon(Icons.save_rounded),
                    label: Text(
                      _sedangMenyimpan
                          ? 'Menyimpan...'
                          : 'Simpan Profil Apotek',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
