import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/pelanggan.dart';
import '../helpers/database_helper.dart';
import 'form_pelanggan_page.dart';

// Halaman Manajemen Master Pelanggan (CRM) dan Navigasi GPS
class KelolaPelangganPage extends StatefulWidget {
  const KelolaPelangganPage({super.key});

  @override
  State<KelolaPelangganPage> createState() => _KelolaPelangganPageState();
}

class _KelolaPelangganPageState extends State<KelolaPelangganPage> {
  final TextEditingController _searchController = TextEditingController();

  List<Pelanggan> _pelangganList = [];
  bool _isLoading = true;

  // Warna tema Baby Pink
  static const Color pinkUtama = Color(0xFFF48FB1);
  static const Color pinkMuda = Color(0xFFFFE4EC);
  static const Color pinkBorder = Color(0xFFFFB6C8);
  static const Color pinkTua = Color(0xFFC75B80);
  static const Color backgroundPink = Color(0xFFFFF5F8);

  @override
  void initState() {
    super.initState();
    _muatDataPelanggan();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Memuat seluruh data pelanggan dari SQLite
  Future<void> _muatDataPelanggan() async {
    if (!mounted) return;

    setState(() => _isLoading = true);

    try {
      final data = await DatabaseHelper.instance.getAllPelanggan();

      if (!mounted) return;

      setState(() {
        _pelangganList = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat pelanggan: $e')));
    }
  }

  // Pencarian berdasarkan nama, nomor WA, atau kode pelanggan
  Future<void> _cariPelanggan(String keyword) async {
    if (keyword.trim().isEmpty) {
      await _muatDataPelanggan();
      return;
    }

    setState(() => _isLoading = true);

    try {
      final data = await DatabaseHelper.instance.searchPelanggan(
        keyword.trim(),
      );

      if (!mounted) return;

      setState(() {
        _pelangganList = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Pencarian gagal: $e')));
    }
  }

  // Membuka rute menuju lokasi pelanggan di Google Maps
  Future<void> _bukaRuteGoogleMaps(
    double latitude,
    double longitude,
    String namaPelanggan,
  ) async {
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
    );

    try {
      final launched = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        await launchUrl(url, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka Google Maps: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Dialog konfirmasi sebelum menghapus pelanggan
  void _konfirmasiHapusPelanggan(Pelanggan pelanggan) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Hapus Pelanggan?'),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus data pelanggan '
          '"${pelanggan.namaPelanggan}" '
          '(${pelanggan.kodePelanggan})?\n\n'
          'Data yang dihapus tidak dapat dipulihkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: pinkTua)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);

              try {
                await DatabaseHelper.instance.deletePelanggan(pelanggan.id!);

                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Pelanggan ${pelanggan.namaPelanggan} berhasil dihapus.',
                    ),
                    backgroundColor: pinkTua,
                  ),
                );

                await _muatDataPelanggan();
              } catch (e) {
                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal menghapus pelanggan: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
  }

  // Membuka form tambah atau edit pelanggan
  Future<void> _bukaFormPelanggan({Pelanggan? pelanggan}) async {
    final refresh = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => FormPelangganPage(pelanggan: pelanggan),
      ),
    );

    if (refresh == true && mounted) {
      await _muatDataPelanggan();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundPink,
      appBar: AppBar(
        title: const Text(
          'Kelola Pelanggan & CRM',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: pinkUtama,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      body: Column(
        children: [
          // Bilah pencarian pelanggan
          Container(
            padding: const EdgeInsets.all(12),
            color: pinkMuda,
            child: TextField(
              controller: _searchController,
              onChanged: _cariPelanggan,
              decoration: InputDecoration(
                hintText: 'Cari nama, nomor WA, atau kode member...',
                prefixIcon: const Icon(Icons.search, color: pinkTua),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _muatDataPelanggan();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 0,
                  horizontal: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: pinkBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: pinkBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: pinkUtama, width: 2),
                ),
              ),
            ),
          ),

          // Daftar pelanggan
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: pinkUtama),
                  )
                : _pelangganList.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 64,
                          color: pinkUtama.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Belum ada data pelanggan.',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: pinkTua,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Klik tombol (+) untuk menambah pelanggan baru.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _pelangganList.length,
                    itemBuilder: (context, index) {
                      final p = _pelangganList[index];
                      final hasGps = p.hasLocation;

                      return Card(
                        elevation: 1.5,
                        margin: const EdgeInsets.only(bottom: 12),
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: pinkBorder),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header pelanggan
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 21,
                                    backgroundColor: pinkMuda,
                                    child: Text(
                                      p.namaPelanggan.isNotEmpty
                                          ? p.namaPelanggan[0].toUpperCase()
                                          : 'P',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: pinkTua,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.namaPelanggan,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF333333),
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Terdaftar: ${p.createdAt}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pinkMuda,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: pinkBorder),
                                    ),
                                    child: Text(
                                      p.kodePelanggan,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: pinkTua,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const Divider(height: 20),

                              // Nomor WhatsApp
                              Row(
                                children: [
                                  const Icon(
                                    Icons.phone,
                                    size: 16,
                                    color: pinkTua,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    p.nomorWa,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),

                              // Alamat pelanggan
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.place,
                                    size: 16,
                                    color: pinkTua,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      p.alamat,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              // Tombol GPS, edit, dan hapus
                              Row(
                                children: [
                                  Expanded(
                                    child: hasGps
                                        ? ElevatedButton.icon(
                                            onPressed: () =>
                                                _bukaRuteGoogleMaps(
                                                  p.latitude!,
                                                  p.longitude!,
                                                  p.namaPelanggan,
                                                ),
                                            icon: const Icon(
                                              Icons.directions,
                                              size: 16,
                                            ),
                                            label: const Text(
                                              'Rute Google Maps',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: pinkUtama,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 10,
                                                  ),
                                            ),
                                          )
                                        : Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade100,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: Colors.grey.shade300,
                                              ),
                                            ),
                                            child: const Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.location_off,
                                                  size: 14,
                                                  color: Colors.grey,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  'GPS Belum Terekam',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                  ),

                                  const SizedBox(width: 6),

                                  // Tombol edit
                                  IconButton.filledTonal(
                                    onPressed: () =>
                                        _bukaFormPelanggan(pelanggan: p),
                                    icon: const Icon(Icons.edit, size: 18),
                                    tooltip: 'Edit Pelanggan',
                                    style: IconButton.styleFrom(
                                      backgroundColor: pinkMuda,
                                      foregroundColor: pinkTua,
                                    ),
                                  ),

                                  // Tombol hapus
                                  IconButton.filledTonal(
                                    onPressed: () =>
                                        _konfirmasiHapusPelanggan(p),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                    ),
                                    tooltip: 'Hapus Pelanggan',
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.red.shade50,
                                      foregroundColor: Colors.red,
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
          ),
        ],
      ),

      // Tombol tambah pelanggan
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaFormPelanggan(),
        backgroundColor: pinkUtama,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Member'),
      ),
    );
  }
}
