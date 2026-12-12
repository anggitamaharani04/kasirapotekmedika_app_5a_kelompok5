import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/produk.dart';
import '../models/karyawan.dart';
import '../models/pelanggan.dart';
import '../models/transaksi.dart';

typedef JsonMap = Map<String, dynamic>;

// Pengelola basis data lokal SQLite Kasir Apotek (Singleton)
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  static const int _dbVersion = 12;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('kasirapotek_v11.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    late final Database db;
    if (kIsWeb) {
      // Gunakan NoWebWorker agar 100% stabil di Chrome/Edge tanpa masalah CORS/Worker
      databaseFactory = databaseFactoryFfiWebNoWebWorker;
      db = await databaseFactory.openDatabase(
        filePath,
        options: OpenDatabaseOptions(
          version: _dbVersion,
          onCreate: _createDB,
          onUpgrade: _onUpgradeDB,
        ),
      );
    } else {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, filePath);
      db = await openDatabase(
        path,
        version: _dbVersion,
        onCreate: _createDB,
        onUpgrade: _onUpgradeDB,
      );
    }

    // Pastikan gambar_path aset lokal (OBT-023, OBT-025) tidak tertimpa URL lama
    await _syncGambarAsetProdukAwal(db);
    return db;
  }

  /// Menyinkronkan path aset lokal produk bawaan agar database lama tidak menyimpan URL lama.
  Future<void> _syncGambarAsetProdukAwal(Database db) async {
    for (final produk in produkAwalSQLite) {
      if (!produk.gambarUrl.startsWith('assets/')) continue;
      final rows = await db.query(
        'produk',
        columns: ['id', 'gambar_path'],
        where: 'kode_produk = ?',
        whereArgs: [produk.kodeProduk],
        limit: 1,
      );
      if (rows.isEmpty) continue;
      final currentPath = (rows.first['gambar_path'] as String? ?? '').trim();
      final isCustomPhoto = currentPath.startsWith('data:image');
      if (!isCustomPhoto && currentPath != produk.gambarUrl) {
        await db.update(
          'produk',
          {'gambar_path': produk.gambarUrl},
          where: 'kode_produk = ?',
          whereArgs: [produk.kodeProduk],
        );
      }
    }
  }

  // Seeding obat awal dari model
  Future<void> _seedProdukAwal(Database db) async {
    final count =
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM produk'),
        ) ??
        0;
    if (count == 0) {
      for (final produk in produkAwalSQLite) {
        await db.insert('produk', produk.toMap());
      }
    }
  }

  // Seeding karyawan awal (Anggita Maharani, Mira Soraya, Salsabella Irhamni Hayati, Aminatu Juhriah)
  Future<void> _seedKaryawanAwal(Database db) async {
    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Anggita Maharani', '1111', 'Apoteker')
    ''');
    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Mira Soraya', '2222', 'Kasir')
    ''');
    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Salsabella Irhamni Hayati', '3333', 'Kasir')
    ''');
    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Aminatu Juhriah', '4444', 'Apoteker')
    ''');
  }

  // Pembuatan 5 tabel saat instalasi pertama
  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_produk TEXT UNIQUE,
        nama_produk TEXT NOT NULL,
        nama_generik TEXT,
        kategori TEXT NOT NULL,
        satuan TEXT DEFAULT 'Strip',
        harga_beli REAL NOT NULL,
        harga_jual REAL NOT NULL,
        stok INTEGER NOT NULL,
        stok_minimum INTEGER DEFAULT 10,
        nomor_batch TEXT,
        tanggal_kedaluwarsa TEXT,
        perlu_resep INTEGER DEFAULT 0,
        gambar_path TEXT,
        diskon_persen INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_karyawan TEXT NOT NULL,
        pin TEXT NOT NULL,
        peran TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_pelanggan TEXT UNIQUE NOT NULL,
        nama_pelanggan TEXT NOT NULL,
        nomor_wa TEXT NOT NULL,
        alamat TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_faktur TEXT UNIQUE NOT NULL,
        tanggal_transaksi TEXT NOT NULL,
        id_karyawan INTEGER NOT NULL,
        id_pelanggan INTEGER,
        total_item INTEGER NOT NULL,
        total_belanja REAL NOT NULL,
        nominal_bayar REAL NOT NULL,
        nominal_kembali REAL NOT NULL,
        metode_pembayaran TEXT NOT NULL,
        status_transaksi TEXT DEFAULT 'SELESAI'
      )
    ''');

    await db.execute('''
      CREATE TABLE detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_produk INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        harga_satuan REAL NOT NULL,
        harga_beli REAL DEFAULT 0,
        jumlah_qty INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi) REFERENCES transaksi (id) ON DELETE CASCADE
      )
    ''');

    await _seedProdukAwal(db);
    await _seedKaryawanAwal(db);

    await db.rawInsert('''
      INSERT INTO pelanggan (kode_pelanggan, nama_pelanggan, nomor_wa, alamat, latitude, longitude, created_at)
      VALUES ('PSN-001', 'Bu Siti Aminah', '081234567890', 'Jl. Hasan Basri No. 12, Banjarmasin', -3.298280, 114.588820, '2026-11-01 09:00:00')
    ''');
    await db.rawInsert('''
      INSERT INTO pelanggan (kode_pelanggan, nama_pelanggan, nomor_wa, alamat, latitude, longitude, created_at)
      VALUES ('PSN-002', 'Pak Budi Santoso', '085712345678', 'Jl. Kayu Tangi II No. 45, Banjarmasin', -3.295410, 114.582150, '2026-11-02 10:30:00')
    ''');
  }

  // Migrasi: tambah kolom obat, perbarui produk & daftar karyawan
  Future _onUpgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 5) {
      const kolomBaru = [
        'ALTER TABLE produk ADD COLUMN nama_generik TEXT',
        "ALTER TABLE produk ADD COLUMN satuan TEXT DEFAULT 'Strip'",
        'ALTER TABLE produk ADD COLUMN stok_minimum INTEGER DEFAULT 10',
        'ALTER TABLE produk ADD COLUMN nomor_batch TEXT',
        'ALTER TABLE produk ADD COLUMN tanggal_kedaluwarsa TEXT',
        'ALTER TABLE produk ADD COLUMN perlu_resep INTEGER DEFAULT 0',
      ];
      for (final sql in kolomBaru) {
        try {
          await db.execute(sql);
        } catch (_) {
          // Kolom sudah ada, lewati
        }
      }
    }

    if (oldVersion < 8) {
      await db.delete('produk');
      for (final produk in produkAwalSQLite) {
        await db.insert('produk', produk.toMap());
      }
    }

    if (oldVersion < 10) {
      await db.delete('karyawan');
      await _seedKaryawanAwal(db);
    }

    if (oldVersion < 11) {
      try {
        await db.execute(
          'ALTER TABLE detail_transaksi ADD COLUMN harga_beli REAL DEFAULT 0',
        );
      } catch (_) {
        // Kolom sudah ada, lewati
      }
    }

    if (oldVersion < 12) {
      await _syncGambarAsetProdukAwal(db);
    }
  }

  // ===== TRANSAKSI POS =====

  // Transaksi ACID: simpan induk, simpan rincian, potong stok otomatis
  Future<int> simpanTransaksi(
    Transaksi transaksi,
    List<DetailTransaksi> details,
  ) async {
    final db = await instance.database;
    return await db.transaction<int>((txn) async {
      final idTransaksi = await txn.insert('transaksi', transaksi.toMap());

      for (final item in details) {
        final detailWithId = DetailTransaksi(
          idTransaksi: idTransaksi,
          idProduk: item.idProduk,
          namaProduk: item.namaProduk,
          hargaSatuan: item.hargaSatuan,
          hargaBeli: item.hargaBeli,
          jumlahQty: item.jumlahQty,
          subtotal: item.subtotal,
        );
        await txn.insert('detail_transaksi', detailWithId.toMap());

        await txn.rawUpdate('UPDATE produk SET stok = stok - ? WHERE id = ?', [
          item.jumlahQty,
          item.idProduk,
        ]);
      }

      return idTransaksi;
    });
  }

  // Seluruh faktur beserta nama kasir dan pasien (JOIN)
  Future<List<Transaksi>> getAllTransaksi() async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT
        t.*,
        k.nama_karyawan AS nama_karyawan,
        p.nama_pelanggan AS nama_pelanggan
      FROM transaksi t
      LEFT JOIN karyawan k ON t.id_karyawan = k.id
      LEFT JOIN pelanggan p ON t.id_pelanggan = p.id
      ORDER BY t.id DESC
    ''');
    return result.map((json) => Transaksi.fromMap(json)).toList();
  }

  Future<List<DetailTransaksi>> getDetailTransaksi(int idTransaksi) async {
    final db = await instance.database;
    final result = await db.query(
      'detail_transaksi',
      where: 'id_transaksi = ?',
      whereArgs: [idTransaksi],
      orderBy: 'id ASC',
    );
    return result.map((json) => DetailTransaksi.fromMap(json)).toList();
  }

  // Ringkasan omzet hari ini
  Future<JsonMap> getRingkasanOmzetHariIni() async {
    return await getRekapLaporan('Harian');
  }

  // Rekap laporan berdasarkan periode: Harian, Mingguan, Bulanan, Tahunan
  Future<JsonMap> getRekapLaporan(String periode) async {
    final db = await instance.database;
    final now = DateTime.now();

    String whereClause;
    List<dynamic> whereArgs;

    switch (periode) {
      case 'Mingguan':
        final mulai = now.subtract(const Duration(days: 6));
        final mulaiStr =
            '${mulai.year}-${mulai.month.toString().padLeft(2, '0')}-${mulai.day.toString().padLeft(2, '0')}T00:00:00';
        whereClause = 'tanggal_transaksi >= ?';
        whereArgs = [mulaiStr];
        break;
      case 'Bulanan':
        final bulanPrefix =
            '${now.year}-${now.month.toString().padLeft(2, '0')}';
        whereClause = 'tanggal_transaksi LIKE ?';
        whereArgs = ['$bulanPrefix%'];
        break;
      case 'Tahunan':
        final tahunPrefix = '${now.year}';
        whereClause = 'tanggal_transaksi LIKE ?';
        whereArgs = ['$tahunPrefix%'];
        break;
      case 'Harian':
      default:
        final hariPrefix =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        whereClause = 'tanggal_transaksi LIKE ?';
        whereArgs = ['$hariPrefix%'];
        break;
    }

    final result = await db.rawQuery('''
      SELECT
        COALESCE(SUM(total_belanja), 0) AS total_omzet,
        COUNT(*) AS total_transaksi,
        COALESCE(SUM(total_item), 0) AS total_item_terjual
      FROM transaksi
      WHERE $whereClause
    ''', whereArgs);

    if (result.isNotEmpty) {
      return {
        'total_omzet': (result[0]['total_omzet'] as num).toDouble(),
        'total_transaksi': (result[0]['total_transaksi'] as num).toInt(),
        'total_item_terjual': (result[0]['total_item_terjual'] as num).toInt(),
      };
    }
    return {'total_omzet': 0.0, 'total_transaksi': 0, 'total_item_terjual': 0};
  }

  // Nomor faktur unik (format: INV-YYYYMMDD-001)
  Future<String> generateNomorFaktur() async {
    final db = await instance.database;
    final now = DateTime.now();
    final dateCode =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count_today FROM transaksi WHERE nomor_faktur LIKE ?',
      ['INV-$dateCode-%'],
    );

    final count = (result[0]['count_today'] as int? ?? 0) + 1;
    return 'INV-$dateCode-${count.toString().padLeft(3, '0')}';
  }

  // ===== ANALITIK: Obat Terlaris =====
  Future<List<JsonMap>> getTopProdukTerlaris({int limit = 5}) async {
    final db = await instance.database;
    return await db.rawQuery(
      '''
      SELECT
        id_produk,
        nama_produk,
        COALESCE(SUM(jumlah_qty), 0) AS total_qty,
        COALESCE(SUM(subtotal), 0) AS total_omzet
      FROM detail_transaksi
      GROUP BY id_produk, nama_produk
      ORDER BY total_qty DESC, total_omzet DESC
      LIMIT ?
    ''',
      [limit],
    );
  }

  // ===== CRUD OBAT =====
  Future<int> insertProduk(Produk produk) async {
    final db = await instance.database;
    return await db.insert('produk', produk.toMap());
  }

  Future<List<Produk>> getAllProduk() async {
    final db = await instance.database;
    final result = await db.query('produk', orderBy: 'id DESC');
    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<List<Produk>> getProdukByKategori(String kategori) async {
    final db = await instance.database;
    if (kategori == 'Semua') return await getAllProduk();
    final result = await db.query(
      'produk',
      where: 'kategori = ?',
      whereArgs: [kategori],
      orderBy: 'id DESC',
    );
    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<List<Produk>> searchProduk(String keyword) async {
    final db = await instance.database;
    final result = await db.query(
      'produk',
      where: 'nama_produk LIKE ? OR kode_produk LIKE ? OR nama_generik LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );
    return result.map((json) => Produk.fromMap(json)).toList();
  }

  // Obat yang sudah / akan kedaluwarsa dalam [hari] ke depan (stok masih ada)
  Future<List<Produk>> getObatHampirKedaluwarsa({int hari = 90}) async {
    final db = await instance.database;
    final batas = DateTime.now()
        .add(Duration(days: hari))
        .toIso8601String()
        .substring(0, 10);
    final result = await db.query(
      'produk',
      where: "tanggal_kedaluwarsa IS NOT NULL AND tanggal_kedaluwarsa != '' AND tanggal_kedaluwarsa <= ? AND stok > 0",
      whereArgs: [batas],
      orderBy: 'tanggal_kedaluwarsa ASC',
    );
    return result.map((json) => Produk.fromMap(json)).toList();
  }

  // Obat dengan stok <= stok minimum
  Future<List<Produk>> getObatStokMenipis() async {
    final db = await instance.database;
    final result = await db.query(
      'produk',
      where: 'stok <= stok_minimum',
      orderBy: 'stok ASC',
    );
    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<int> updateProduk(Produk produk) async {
    final db = await instance.database;
    return await db.update(
      'produk',
      produk.toMap(),
      where: 'id = ?',
      whereArgs: [produk.id],
    );
  }

  Future<int> deleteProduk(int id) async {
    final db = await instance.database;
    return await db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countProduk() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as total FROM produk');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ===== CRUD KARYAWAN =====
  Future<int> insertKaryawan(Karyawan karyawan) async {
    final db = await instance.database;
    return await db.insert('karyawan', karyawan.toMap());
  }

  Future<List<Karyawan>> getAllKaryawan() async {
    final db = await instance.database;
    final result = await db.query('karyawan', orderBy: 'id ASC');
    return result.map((json) => Karyawan.fromMap(json)).toList();
  }

  Future<int> updateKaryawan(Karyawan karyawan) async {
    final db = await instance.database;
    return await db.update(
      'karyawan',
      karyawan.toMap(),
      where: 'id = ?',
      whereArgs: [karyawan.id],
    );
  }

  Future<int> deleteKaryawan(int id) async {
    final db = await instance.database;
    return await db.delete('karyawan', where: 'id = ?', whereArgs: [id]);
  }

  // ===== CRUD PELANGGAN (PASIEN) =====
  Future<int> insertPelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;
    return await db.insert('pelanggan', pelanggan.toMap());
  }

  Future<List<Pelanggan>> getAllPelanggan() async {
    final db = await instance.database;
    final result = await db.query('pelanggan', orderBy: 'id DESC');
    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  Future<List<Pelanggan>> searchPelanggan(String keyword) async {
    final db = await instance.database;
    final result = await db.query(
      'pelanggan',
      where:
          'nama_pelanggan LIKE ? OR nomor_wa LIKE ? OR kode_pelanggan LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );
    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  Future<int> updatePelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;
    return await db.update(
      'pelanggan',
      pelanggan.toMap(),
      where: 'id = ?',
      whereArgs: [pelanggan.id],
    );
  }

  Future<int> deletePelanggan(int id) async {
    final db = await instance.database;
    return await db.delete('pelanggan', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countPelanggan() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as total FROM pelanggan');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getJumlahPelanggan() async {
    return await countPelanggan();
  }
}
