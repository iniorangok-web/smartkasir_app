import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/produk.dart';
import '../models/karyawan.dart';
import '../models/pelanggan.dart';

// Kelas pengelola koneksi dan operasi database SQLite SmartKasir
class DatabaseHelper {
  // --- 1. DESIGN PATTERN SINGLETON ---
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  // --- 2. GETTER DATABASE ASINKRON ---
  Future<Database> get database async {
    if (_database != null) {
      await _seedProdukAwal(_database!);
      return _database!;
    }

    _database = await _initDB('smartkasir.db');
    await _seedProdukAwal(_database!);
    return _database!;
  }

  // --- 3. INISIALISASI DATABASE VERSI 3 ---
  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;

      return await databaseFactory.openDatabase(
        filePath,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: _createDB,
          onUpgrade: _onUpgradeDB,
        ),
      );
    } else {
      final dbPath = await getDatabasesPath();
      final pathDB = join(dbPath, filePath);

      return await openDatabase(
        pathDB,
        version: 3,
        onCreate: _createDB,
        onUpgrade: _onUpgradeDB,
      );
    }
  }

  // --- 4. SEEDING PRODUK AWAL ---
  Future<void> _seedProdukAwal(Database db) async {
    try {
      final count =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM produk'),
          ) ??
          0;

      if (count == 0) {
        final batch = db.batch();

        for (final produk in produkAwalSQLite) {
          final data = produk.toMap();
          data.remove('id');
          batch.insert('produk', data);
        }

        await batch.commit(noResult: true);
      }
    } catch (_) {
      // Tabel produk belum tersedia.
    }
  }

  // --- 5. MEMBUAT TABEL DATABASE BARU ---
  Future<void> _createDB(Database db, int version) async {
    // Tabel Produk
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_produk TEXT NOT NULL UNIQUE,
        nama_produk TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga_beli REAL NOT NULL,
        harga_jual REAL NOT NULL,
        stok INTEGER NOT NULL,
        gambar_path TEXT,
        diskon_persen INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');

    await _seedProdukAwal(db);

    // Tabel Karyawan
    await db.execute('''
      CREATE TABLE karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_karyawan TEXT NOT NULL,
        pin TEXT NOT NULL,
        peran TEXT NOT NULL
      )
    ''');

    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Ahmad Kasir', '1234', 'Kasir')
    ''');

    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Siti Supervisor', '8888', 'Manajer')
    ''');

    // Tabel Pelanggan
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

    // Data Pelanggan Awal
    await db.insert('pelanggan', {
      'kode_pelanggan': 'CUST-001',
      'nama_pelanggan': 'Warung Bu Siti',
      'nomor_wa': '081234567890',
      'alamat': 'Jl. Hasan Basri No. 12, Banjarmasin',
      'latitude': -3.298280,
      'longitude': 114.588820,
      'created_at': '2026-11-01 09:00:00',
    });

    await db.insert('pelanggan', {
      'kode_pelanggan': 'CUST-002',
      'nama_pelanggan': 'Budi Santoso',
      'nomor_wa': '085712345678',
      'alamat': 'Jl. Kayu Tangi II No. 45, Banjarmasin',
      'latitude': -3.295410,
      'longitude': 114.582150,
      'created_at': '2026-11-02 10:30:00',
    });
  }

  // --- 6. MIGRASI DATABASE ---
  Future<void> _onUpgradeDB(Database db, int oldVersion, int newVersion) async {
    // Migrasi ke versi 2: Tabel Karyawan
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS karyawan (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nama_karyawan TEXT NOT NULL,
          pin TEXT NOT NULL,
          peran TEXT NOT NULL
        )
      ''');

      final count =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM karyawan'),
          ) ??
          0;

      if (count == 0) {
        await db.insert('karyawan', {
          'nama_karyawan': 'Ahmad Kasir',
          'pin': '1234',
          'peran': 'Kasir',
        });

        await db.insert('karyawan', {
          'nama_karyawan': 'Siti Supervisor',
          'pin': '8888',
          'peran': 'Manajer',
        });
      }
    }

    // Migrasi ke versi 3: Tabel Pelanggan
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS pelanggan (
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

      final count =
          Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM pelanggan'),
          ) ??
          0;

      if (count == 0) {
        await db.insert('pelanggan', {
          'kode_pelanggan': 'CUST-001',
          'nama_pelanggan': 'Warung Bu Siti',
          'nomor_wa': '081234567890',
          'alamat': 'Jl. Hasan Basri No. 12, Banjarmasin',
          'latitude': -3.298280,
          'longitude': 114.588820,
          'created_at': '2026-11-01 09:00:00',
        });

        await db.insert('pelanggan', {
          'kode_pelanggan': 'CUST-002',
          'nama_pelanggan': 'Budi Santoso',
          'nomor_wa': '085712345678',
          'alamat': 'Jl. Kayu Tangi II No. 45, Banjarmasin',
          'latitude': -3.295410,
          'longitude': 114.582150,
          'created_at': '2026-11-02 10:30:00',
        });
      }
    }
  }

  // ==========================================
  // METODE CRUD: TABEL PELANGGAN
  // ==========================================

  // CREATE: Menambahkan pelanggan
  Future<int> insertPelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;
    return await db.insert('pelanggan', pelanggan.toMap());
  }

  // READ: Mengambil seluruh pelanggan
  Future<List<Pelanggan>> getAllPelanggan() async {
    final db = await instance.database;
    final result = await db.query('pelanggan', orderBy: 'id DESC');

    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  // SEARCH: Mencari pelanggan
  Future<List<Pelanggan>> searchPelanggan(String keyword) async {
    final db = await instance.database;

    final result = await db.query(
      'pelanggan',
      where: '''
        nama_pelanggan LIKE ?
        OR nomor_wa LIKE ?
        OR kode_pelanggan LIKE ?
      ''',
      whereArgs: ['%$keyword%', '%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );

    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  // UPDATE: Memperbarui pelanggan
  Future<int> updatePelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;

    return await db.update(
      'pelanggan',
      pelanggan.toMap(),
      where: 'id = ?',
      whereArgs: [pelanggan.id],
    );
  }

  // DELETE: Menghapus pelanggan
  Future<int> deletePelanggan(int id) async {
    final db = await instance.database;

    return await db.delete('pelanggan', where: 'id = ?', whereArgs: [id]);
  }

  // COUNT: Menghitung jumlah pelanggan
  Future<int> countPelanggan() async {
    final db = await instance.database;

    final result = await db.rawQuery('SELECT COUNT(*) as total FROM pelanggan');

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ==========================================
  // METODE CRUD: TABEL KARYAWAN
  // ==========================================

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

  // ==========================================
  // METODE CRUD: TABEL PRODUK
  // ==========================================

  Future<int> insertProduk(Produk produk) async {
    final db = await instance.database;

    final data = produk.toMap();
    data.remove('id');

    return await db.insert(
      'produk',
      data,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Produk>> getAllProduk() async {
    final db = await instance.database;

    final result = await db.query('produk', orderBy: 'harga_jual ASC');

    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<List<Produk>> getProdukByKategori(String kategori) async {
    final db = await instance.database;

    if (kategori == 'Semua') {
      return await getAllProduk();
    }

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
      where: '''
        kode_produk LIKE ?
        OR nama_produk LIKE ?
        OR kategori LIKE ?
      ''',
      whereArgs: ['%$keyword%', '%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );

    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<int> updateProduk(Produk produk) async {
    final db = await instance.database;

    if (produk.id == null) {
      throw ArgumentError('ID produk tidak boleh kosong saat edit.');
    }

    final data = produk.toMap();
    data.remove('id');

    return await db.update(
      'produk',
      data,
      where: 'id = ?',
      whereArgs: [produk.id],
    );
  }

  Future<int> deleteProduk(int id) async {
    final db = await instance.database;

    return await db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  // --- MENUTUP KONEKSI DATABASE ---
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
