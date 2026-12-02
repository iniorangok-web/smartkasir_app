
// Halaman Riwayat Penjualan & Rekapitulasi Omzet Kasir SmartKasir

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../models/transaksi.dart';

// ==========================================
// HALAMAN RIWAYAT TRANSAKSI
// ==========================================

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() =>
      _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState extends State<RiwayatTransaksiPage> {
  // Format mata uang Rupiah
  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  // Tema Baby Pink
  final Color _pink = const Color(0xFFFFB6C1);
  final Color _pinkDark = const Color(0xFFFF91A4);
  final Color _pinkBackground = const Color(0xFFFFF5F7);
  final Color _pinkSoft = const Color(0xFFFFE4E9);

  // Future daftar transaksi dan ringkasan omzet
  late Future<List<Transaksi>> _transaksiFuture;
  late Future<Map<String, dynamic>> _omzetFuture;

  @override
  void initState() {
    super.initState();

    _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();
    _omzetFuture = DatabaseHelper.instance.getRingkasanOmzetHariIni();
  }

  // Memuat ulang data transaksi dan omzet
  Future<void> _muatDataRiwayat() async {
    setState(() {
      _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();
      _omzetFuture =
          DatabaseHelper.instance.getRingkasanOmzetHariIni();
    });

    await Future.wait([
      _transaksiFuture,
      _omzetFuture,
    ]);
  }

  // Format tanggal transaksi
  String _formatTanggal(String isoString) {
    try {
      final dt = DateTime.parse(isoString);
      return DateFormat('dd MMM yyyy, HH:mm').format(dt);
    } catch (_) {
      return isoString;
    }
  }

  // ==========================================
  // MENAMPILKAN DETAIL TRANSAKSI
  // ==========================================

  Future<void> _tampilkanDetailTransaksi(Transaksi trx) async {
    final details = await DatabaseHelper.instance
        .getDetailTransaksi(trx.id!);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(
                Icons.receipt_long,
                color: _pinkDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  trx.nomorFaktur,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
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
                // Informasi transaksi
                Text(
                  'Waktu: ${_formatTanggal(trx.tanggalTransaksi)}',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kasir: ${trx.namaKaryawan ?? "Kasir"}',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pelanggan: ${trx.namaPelanggan ?? "Pelanggan Umum"}',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  'Metode: ${trx.metodePembayaran}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const Divider(height: 24),

                const Text(
                  'Rincian Belanja:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 8),

                // Daftar barang yang dibeli
                ...details.map(
                  (d) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.namaProduk,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${_currency.format(d.hargaSatuan)} x ${d.jumlahQty}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _currency.format(d.subtotal),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Divider(height: 24),

                // Ringkasan pembayaran
                _barisPembayaran(
                  'Total Tagihan:',
                  _currency.format(trx.totalBelanja),
                  tebal: true,
                  warna: _pinkDark,
                ),

                _barisPembayaran(
                  'Nominal Bayar:',
                  _currency.format(trx.nominalBayar),
                ),

                _barisPembayaran(
                  'Kembalian:',
                  _currency.format(trx.nominalKembali),
                  warna: Colors.green.shade700,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Tutup',
                style: TextStyle(color: _pinkDark),
              ),
            ),
          ],
        );
      },
    );
  }

  // Widget baris informasi pembayaran
  Widget _barisPembayaran(
    String judul,
    String nilai, {
    bool tebal = false,
    Color? warna,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            judul,
            style: TextStyle(
              fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
            ),
          ),
          Text(
            nilai,
            style: TextStyle(
              fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
              color: warna,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAMPILAN UTAMA
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pinkBackground,

      appBar: AppBar(
        title: const Text(
          'Riwayat Penjualan & Laporan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: _pinkDark,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan Laporan',
            onPressed: _muatDataRiwayat,
          ),
        ],
      ),

      body: RefreshIndicator(
        color: _pinkDark,
        onRefresh: _muatDataRiwayat,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ==================================
              // 1. BANNER RINGKASAN OMZET HARI INI
              // ==================================

              FutureBuilder<Map<String, dynamic>>(
                future: _omzetFuture,
                builder: (context, snapshot) {
                  final omzet =
                      snapshot.data?['total_omzet'] ?? 0.0;

                  final totalTrx =
                      snapshot.data?['total_transaksi'] ?? 0;

                  final totalItem =
                      snapshot.data?['total_item_terjual'] ?? 0;

                  return Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    color: _pinkDark,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Omzet Penjualan Hari Ini',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),

                              Container(
                                padding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(
                                    alpha: 0.2,
                                  ),
                                  borderRadius:
                                      BorderRadius.circular(20),
                                ),
                                child: Text(
                                  DateFormat('dd MMMM yyyy')
                                      .format(DateTime.now()),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          if (snapshot.connectionState ==
                              ConnectionState.waiting)
                            const LinearProgressIndicator(
                              color: Colors.white,
                              backgroundColor: Colors.white24,
                            )
                          else if (snapshot.hasError)
                            const Text(
                              'Gagal memuat omzet',
                              style: TextStyle(color: Colors.white),
                            )
                          else
                            Text(
                              _currency.format(omzet),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                          const Divider(
                            color: Colors.white38,
                            height: 24,
                          ),

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Total Transaksi',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      '$totalTrx Faktur',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Produk Terjual',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      '$totalItem Pcs',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // ==================================
              // 2. JUDUL DAFTAR TRANSAKSI
              // ==================================

              const Text(
                'Daftar Faktur Transaksi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFD85D78),
                ),
              ),

              const SizedBox(height: 12),

              // ==================================
              // 3. DAFTAR KARTU FAKTUR DARI SQLITE
              // ==================================

              FutureBuilder<List<Transaksi>>(
                future: _transaksiFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(
                          color: Color(0xFFFF91A4),
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Terjadi kesalahan: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  final daftar = snapshot.data ?? [];

                  if (daftar.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 40,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 60,
                              color: _pink,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Belum ada transaksi tercatat',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    itemCount: daftar.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final trx = daftar[index];

                      return Card(
                        elevation: 2,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(16),
                          side: BorderSide(
                            color: _pinkSoft,
                          ),
                        ),
                        child: ListTile(
                          onTap: () =>
                              _tampilkanDetailTransaksi(trx),

                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),

                          leading: CircleAvatar(
                            backgroundColor: _pinkSoft,
                            child: Icon(
                              Icons.point_of_sale,
                              color: _pinkDark,
                            ),
                          ),

                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  trx.nomorFaktur,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),

                              Container(
                                padding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: trx.metodePembayaran ==
                                          'TUNAI'
                                      ? Colors.green.shade50
                                      : Colors.blue.shade50,
                                  borderRadius:
                                      BorderRadius.circular(6),
                                ),
                                child: Text(
                                  trx.metodePembayaran,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: trx.metodePembayaran ==
                                            'TUNAI'
                                        ? Colors.green.shade800
                                        : Colors.blue.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          subtitle: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 5),

                              Text(
                                '${_formatTanggal(trx.tanggalTransaksi)} • ${trx.totalItem} Item',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),

                              Text(
                                'Kasir: ${trx.namaKaryawan ?? "Kasir"} | Member: ${trx.namaPelanggan ?? "Umum"}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),

                          trailing: Column(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            crossAxisAlignment:
                                CrossAxisAlignment.end,
                            children: [
                              Text(
                                _currency.format(
                                  trx.totalBelanja,
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _pinkDark,
                                  fontSize: 12,
                                ),
                              ),

                              const SizedBox(height: 4),

                              Text(
                                'Lihat Detail >',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: _pinkDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
