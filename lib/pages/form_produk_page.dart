import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/produk_image_helper.dart';
import '../models/produk.dart';

// Formulir dwifungsi: Tambah Obat Baru ATAU Edit Obat
class FormProdukPage extends StatefulWidget {
  // null = Tambah Baru, terisi = Edit
  final Produk? produk;

  const FormProdukPage({super.key, this.produk});

  @override
  State<FormProdukPage> createState() => _FormProdukPageState();
}

class _FormProdukPageState extends State<FormProdukPage> {
  static const _bgLight = Color(0xFFF8FAFC);
  static const _surfaceWhite = Color(0xFFFFFFFF);
  static const _emeraldDark = Color(0xFF064E3B);
  static const _tealAccent = Color(0xFF0D9488);
  static const _mintSoft = Color(0xFFCCFBF1);
  static const _borderSoft = Color(0xFFE2E8F0);
  static const _textPrimary = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF64748B);
  static const _dangerColor = Color(0xFFBE123C);

  final _formKey = GlobalKey<FormState>();

  final _kodeController = TextEditingController();
  final _namaController = TextEditingController();
  final _generikController = TextEditingController();
  final _hargaBeliController = TextEditingController();
  final _hargaJualController = TextEditingController();
  final _stokController = TextEditingController();
  final _stokMinController = TextEditingController(text: '10');
  final _batchController = TextEditingController();
  final _expController = TextEditingController();
  final _diskonController = TextEditingController(text: '0');

  String _kategoriTerpilih = 'Obat Bebas';
  final List<String> _kategoriList = [
    'Obat Bebas',
    'Bebas Terbatas',
    'Obat Keras',
    'Suplemen',
    'Alkes',
  ];

  String _satuanTerpilih = 'Strip';
  final List<String> _satuanList = [
    'Strip',
    'Tablet',
    'Kapsul',
    'Botol',
    'Tube',
    'Sachet',
    'Box',
    'Pcs',
  ];

  bool _perluResep = false;

  final ImagePicker _imagePicker = ImagePicker();
  String _gambarUrl = ''; // kosong = ikon obat bawaan

  bool _sedangMenyimpan = false;

  bool get _isEditMode => widget.produk != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final p = widget.produk!;
      _kodeController.text = p.kodeProduk;
      _namaController.text = p.nama;
      _generikController.text = p.namaGenerik;
      _kategoriTerpilih = _kategoriList.contains(p.kategori)
          ? p.kategori
          : 'Obat Bebas';
      _satuanTerpilih = _satuanList.contains(p.satuan) ? p.satuan : 'Strip';
      _hargaBeliController.text = p.hargaBeli.toInt().toString();
      _hargaJualController.text = p.hargaJual.toInt().toString();
      _stokController.text = p.stok.toString();
      _stokMinController.text = p.stokMinimum.toString();
      _batchController.text = p.nomorBatch;
      _expController.text = p.tanggalKedaluwarsa;
      _diskonController.text = p.diskonPersen.toString();
      _perluResep = p.perluResep;
      _gambarUrl = p.gambarUrl;
    } else {
      _kodeController.text =
          'OBT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    }
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _generikController.dispose();
    _hargaBeliController.dispose();
    _hargaJualController.dispose();
    _stokController.dispose();
    _stokMinController.dispose();
    _batchController.dispose();
    _expController.dispose();
    _diskonController.dispose();
    super.dispose();
  }

  // Ambil foto dari Kamera atau Galeri
  Future<void> _ambilFotoProduk(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 480,
        maxHeight: 480,
        imageQuality: 75,
      );
      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();
      final b64Str = base64Encode(bytes);

      setState(() => _gambarUrl = 'data:image/jpeg;base64,$b64Str');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto obat berhasil diambil dan dikompresi!'),
          backgroundColor: _emeraldDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $e'),
          backgroundColor: _dangerColor,
        ),
      );
    }
  }

  // Pilih tanggal kedaluwarsa
  Future<void> _pilihTanggalExp() async {
    final awal =
        DateTime.tryParse(_expController.text) ??
        DateTime.now().add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: awal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2045),
      helpText: 'Pilih Tanggal Kedaluwarsa',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: _emeraldDark,
              onPrimary: Colors.white,
              secondary: _tealAccent,
              surface: _surfaceWhite,
              onSurface: _textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _expController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  // Simpan / perbarui data ke SQLite
  Future<void> _simpanKeDatabase() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _sedangMenyimpan = true);

    try {
      final produkData = Produk(
        id: _isEditMode ? widget.produk!.id : null,
        kodeProduk: _kodeController.text.trim(),
        nama: _namaController.text.trim(),
        namaGenerik: _generikController.text.trim(),
        kategori: _kategoriTerpilih,
        satuan: _satuanTerpilih,
        hargaBeli: double.parse(_hargaBeliController.text.trim()),
        hargaJual: double.parse(_hargaJualController.text.trim()),
        stok: int.parse(_stokController.text.trim()),
        stokMinimum: int.tryParse(_stokMinController.text.trim()) ?? 10,
        nomorBatch: _batchController.text.trim(),
        tanggalKedaluwarsa: _expController.text.trim(),
        perluResep: _perluResep,
        gambarUrl: _gambarUrl,
        diskonPersen: int.tryParse(_diskonController.text.trim()) ?? 0,
      );

      if (_isEditMode) {
        await DatabaseHelper.instance.updateProduk(produkData);
      } else {
        await DatabaseHelper.instance.insertProduk(produkData);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Data obat "${produkData.nama}" berhasil diperbarui!'
                : 'Obat "${produkData.nama}" berhasil disimpan!',
          ),
          backgroundColor: _emeraldDark,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final pesan = e.toString().contains('UNIQUE')
          ? 'Kode obat sudah dipakai, gunakan kode lain.'
          : 'Gagal menyimpan: $e';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesan), backgroundColor: _dangerColor),
      );
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  InputDecoration _dekorasi(
    String label,
    IconData icon, {
    String? hint,
    Color? fillColor,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _textMuted, fontSize: 13),
      floatingLabelStyle: const TextStyle(
        color: _emeraldDark,
        fontWeight: FontWeight.w700,
      ),
      hintText: hint,
      hintStyle: const TextStyle(color: _textMuted, fontSize: 13),
      prefixIcon: Icon(icon, color: _tealAccent),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _tealAccent, width: 1.6),
      ),
      filled: true,
      fillColor: fillColor ?? _surfaceWhite,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        title: Text(
          _isEditMode ? 'Edit Data Obat' : 'Tambah Obat Baru',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: _textPrimary,
          ),
        ),
        backgroundColor: _surfaceWhite,
        foregroundColor: _emeraldDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _borderSoft),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Banner info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _mintSoft.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _tealAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isEditMode ? Icons.edit_note : Icons.playlist_add_check,
                      color: _emeraldDark,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEditMode
                            ? 'Anda sedang mengedit obat: ${widget.produk!.nama}'
                            : 'Pastikan harga jual lebih besar dari harga modal dan tanggal kedaluwarsa benar.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: _emeraldDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Kartu foto obat
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _surfaceWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borderSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          size: 18,
                          color: _emeraldDark,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Foto Kemasan Obat (Kamera / Galeri)',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: _textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 145,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: _bgLight,
                          border: Border.all(color: _borderSoft),
                        ),
                        child: ProdukImageHelper.buildImage(
                          gambarUrl: _gambarUrl,
                          kodeProduk: _kodeController.text,
                          namaProduk: _namaController.text,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.photo_camera, size: 18),
                            label: const Text(
                              'Kamera',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _emeraldDark,
                              side: const BorderSide(color: _tealAccent),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () =>
                                _ambilFotoProduk(ImageSource.camera),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'Galeri Foto',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _emeraldDark,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () =>
                                _ambilFotoProduk(ImageSource.gallery),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 1. Kode
              TextFormField(
                controller: _kodeController,
                readOnly: _isEditMode,
                style: const TextStyle(
                  color: _textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _dekorasi(
                  'Kode Obat / Barcode',
                  Icons.qr_code,
                  fillColor: _isEditMode ? _bgLight : _surfaceWhite,
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Kode wajib diisi'
                    : null,
              ),
              const SizedBox(height: 16),

              // 2. Nama dagang
              TextFormField(
                controller: _namaController,
                style: const TextStyle(color: _textPrimary),
                decoration: _dekorasi(
                  'Nama Obat (Nama Dagang)',
                  Icons.medication_outlined,
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Nama obat tidak boleh kosong'
                    : null,
              ),
              const SizedBox(height: 16),

              // 3. Nama generik
              TextFormField(
                controller: _generikController,
                style: const TextStyle(color: _textPrimary),
                decoration: _dekorasi(
                  'Nama Generik / Zat Aktif (opsional)',
                  Icons.science_outlined,
                ),
              ),
              const SizedBox(height: 16),

              // 4. Golongan & satuan
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      initialValue: _kategoriTerpilih,
                      isExpanded: true,
                      dropdownColor: _surfaceWhite,
                      decoration: _dekorasi(
                        'Golongan',
                        Icons.category_outlined,
                      ),
                      items: _kategoriList
                          .map(
                            (k) => DropdownMenuItem(
                              value: k,
                              child: Text(
                                k,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: _textPrimary),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() {
                          _kategoriTerpilih = val;
                          // Obat Keras otomatis wajib resep
                          if (val == 'Obat Keras') _perluResep = true;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _satuanTerpilih,
                      isExpanded: true,
                      dropdownColor: _surfaceWhite,
                      decoration: _dekorasi('Satuan', Icons.straighten),
                      items: _satuanList
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(
                                s,
                                style: const TextStyle(color: _textPrimary),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _satuanTerpilih = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 5. Switch resep
              Container(
                decoration: BoxDecoration(
                  color: _perluResep ? const Color(0xFFFFF1F2) : _surfaceWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _perluResep
                        ? _dangerColor.withValues(alpha: 0.45)
                        : _borderSoft,
                  ),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    title: const Text(
                      'Wajib Resep Dokter',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    subtitle: const Text(
                      'Kasir akan meminta konfirmasi resep saat obat dijual',
                      style: TextStyle(fontSize: 11, color: _textMuted),
                    ),
                    value: _perluResep,
                    activeThumbColor: Colors.white,
                    activeTrackColor: _dangerColor,
                    onChanged: (val) => setState(() => _perluResep = val),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 6. Harga beli & jual
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _hargaBeliController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(color: _textPrimary),
                      decoration: _dekorasi(
                        'Harga Modal (Rp)',
                        Icons.monetization_on_outlined,
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Wajib diisi';
                        }
                        if ((double.tryParse(val) ?? 0) <= 0) {
                          return 'Harus > 0';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _hargaJualController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(color: _textPrimary),
                      decoration: _dekorasi(
                        'Harga Jual (Rp)',
                        Icons.price_check,
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Wajib diisi';
                        final jual = double.tryParse(val) ?? 0;
                        final beli =
                            double.tryParse(_hargaBeliController.text) ?? 0;
                        if (jual <= 0) return 'Harus > 0';
                        if (jual <= beli) return 'Harus > Modal';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 7. Stok & stok minimum
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stokController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(color: _textPrimary),
                      decoration: _dekorasi(
                        'Stok Fisik',
                        Icons.inventory_2_outlined,
                      ),
                      validator: (val) => val == null || val.isEmpty
                          ? 'Stok wajib diisi'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stokMinController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(color: _textPrimary),
                      decoration: _dekorasi(
                        'Stok Minimum',
                        Icons.warning_amber_outlined,
                      ),
                      validator: (val) =>
                          val == null || val.isEmpty ? 'Wajib diisi' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 8. Batch & kedaluwarsa
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _batchController,
                      style: const TextStyle(color: _textPrimary),
                      decoration: _dekorasi('Nomor Batch', Icons.tag),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _expController,
                      readOnly: true,
                      onTap: _pilihTanggalExp,
                      style: const TextStyle(color: _textPrimary),
                      decoration: _dekorasi(
                        'Kedaluwarsa',
                        Icons.event_busy_outlined,
                        hint: 'Pilih tanggal',
                      ),
                      validator: (val) =>
                          val == null || val.isEmpty ? 'Wajib diisi' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 9. Diskon
              TextFormField(
                controller: _diskonController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(color: _textPrimary),
                decoration: _dekorasi('Diskon (%)', Icons.discount_outlined),
                validator: (val) {
                  final d = int.tryParse(val ?? '0') ?? 0;
                  if (d < 0 || d > 100) return 'Isi 0 - 100';
                  return null;
                },
              ),
              const SizedBox(height: 30),

              // Tombol simpan
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _sedangMenyimpan ? null : _simpanKeDatabase,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _emeraldDark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _sedangMenyimpan
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          _isEditMode
                              ? Icons.check_circle_outline
                              : Icons.save_outlined,
                        ),
                  label: Text(
                    _isEditMode ? 'PERBARUI DATA OBAT' : 'SIMPAN OBAT',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
