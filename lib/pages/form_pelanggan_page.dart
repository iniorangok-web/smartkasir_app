import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

import '../models/pelanggan.dart';
import '../helpers/database_helper.dart';

// Form tambah dan edit data pelanggan SmartKasir
class FormPelangganPage extends StatefulWidget {
  final Pelanggan? pelanggan;

  const FormPelangganPage({super.key, this.pelanggan});

  @override
  State<FormPelangganPage> createState() => _FormPelangganPageState();
}

class _FormPelangganPageState extends State<FormPelangganPage> {
  // TEMA BABY PINK
  static const Color pinkUtama = Color(0xFFF48FB1);
  static const Color pinkTua = Color(0xFFEC407A);
  static const Color pinkMuda = Color(0xFFF8BBD0);
  static const Color backgroundPink = Color(0xFFFFF5F8);
  static const Color teksPink = Color(0xFFAD6680);

  final _formKey = GlobalKey<FormState>();

  // Kontroler input pelanggan
  late TextEditingController _kodeController;
  late TextEditingController _namaController;
  late TextEditingController _nomorWaController;
  late TextEditingController _alamatController;
  late TextEditingController _latitudeController;
  late TextEditingController _longitudeController;

  bool _isLoadingGps = false;
  bool _isSaving = false;

  bool get _isEdit => widget.pelanggan != null;

  @override
  void initState() {
    super.initState();

    final autoKode =
        'CUST-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';

    _kodeController = TextEditingController(
      text: _isEdit ? widget.pelanggan!.kodePelanggan : autoKode,
    );

    _namaController = TextEditingController(
      text: _isEdit ? widget.pelanggan!.namaPelanggan : '',
    );

    _nomorWaController = TextEditingController(
      text: _isEdit ? widget.pelanggan!.nomorWa : '',
    );

    _alamatController = TextEditingController(
      text: _isEdit ? widget.pelanggan!.alamat : '',
    );

    _latitudeController = TextEditingController(
      text: _isEdit && widget.pelanggan!.latitude != null
          ? widget.pelanggan!.latitude.toString()
          : '',
    );

    _longitudeController = TextEditingController(
      text: _isEdit && widget.pelanggan!.longitude != null
          ? widget.pelanggan!.longitude.toString()
          : '',
    );
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _nomorWaController.dispose();
    _alamatController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  // ==========================================
  // FUNGSI MENGAMBIL KOORDINAT GPS
  // ==========================================

  Future<void> _ambilKoordinatGps() async {
    setState(() {
      _isLoadingGps = true;
    });

    try {
      // Memeriksa apakah layanan GPS aktif
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Layanan GPS perangkat belum aktif. Silakan aktifkan GPS Anda.',
            ),
            backgroundColor: Colors.orange,
          ),
        );

        setState(() => _isLoadingGps = false);
        return;
      }

      // Memeriksa izin lokasi
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();

        if (permission == LocationPermission.denied) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Izin akses lokasi ditolak oleh pengguna.'),
              backgroundColor: Colors.red,
            ),
          );

          setState(() => _isLoadingGps = false);
          return;
        }
      }

      // Menangani izin yang ditolak permanen
      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Izin lokasi ditolak permanen. Buka pengaturan aplikasi untuk mengizinkan.',
            ),
            backgroundColor: Colors.red,
          ),
        );

        setState(() => _isLoadingGps = false);
        return;
      }

      // Mengambil posisi GPS dengan akurasi tinggi
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      
      if (!mounted) return;

      // Mengisi koordinat secara otomatis
      setState(() {
        _latitudeController.text = position.latitude.toStringAsFixed(6);

        _longitudeController.text = position.longitude.toStringAsFixed(6);

        _isLoadingGps = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Titik GPS berhasil dikunci: '
            '(${position.latitude.toStringAsFixed(6)}, '
            '${position.longitude.toStringAsFixed(6)})',
          ),
          backgroundColor: pinkTua,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _isLoadingGps = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil koordinat GPS: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ==========================================
  // FUNGSI SIMPAN DATA PELANGGAN
  // ==========================================

  Future<void> _simpanPelanggan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final now = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());

      final double? lat = double.tryParse(_latitudeController.text.trim());

      final double? lng = double.tryParse(_longitudeController.text.trim());

      final pelangganBaru = Pelanggan(
        id: _isEdit ? widget.pelanggan!.id : null,
        kodePelanggan: _kodeController.text.trim(),
        namaPelanggan: _namaController.text.trim(),
        nomorWa: _nomorWaController.text.trim(),
        alamat: _alamatController.text.trim(),
        latitude: lat,
        longitude: lng,
        createdAt: _isEdit ? widget.pelanggan!.createdAt : now,
      );

      if (_isEdit) {
        await DatabaseHelper.instance.updatePelanggan(pelangganBaru);
      } else {
        await DatabaseHelper.instance.insertPelanggan(pelangganBaru);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Data pelanggan berhasil diperbarui!'
                : 'Pelanggan baru berhasil ditambahkan!',
          ),
          backgroundColor: pinkTua,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan saat menyimpan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // ==========================================
  // WIDGET TAMPILAN FORM
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: pinkTua, primary: pinkTua),
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: const TextStyle(color: teksPink),
          prefixIconColor: pinkTua,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: pinkMuda),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: pinkTua, width: 1.8),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: backgroundPink,

        appBar: AppBar(
          title: Text(
            _isEdit ? 'Edit Data Pelanggan' : 'Tambah Pelanggan Baru',
          ),
          backgroundColor: pinkUtama,
          foregroundColor: Colors.white,
          elevation: 0,
        ),

        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Banner informasi
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: pinkMuda),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: pinkTua),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Rekam nomor WhatsApp untuk pengiriman '
                          'nota digital dan simpan titik koordinat '
                          'GPS untuk rute pengantaran pesanan.',
                          style: TextStyle(fontSize: 12, color: teksPink),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 1. KODE PELANGGAN
                TextFormField(
                  controller: _kodeController,
                  decoration: const InputDecoration(
                    labelText: 'Kode Member / ID Pelanggan *',
                    hintText: 'Contoh: CUST-001',
                    prefixIcon: Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Kode pelanggan tidak boleh kosong';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // 2. NAMA PELANGGAN
                TextFormField(
                  controller: _namaController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap Pelanggan *',
                    hintText: 'Contoh: Warung Berkah Ibu Rini',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama pelanggan wajib diisi';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // 3. NOMOR WHATSAPP
                TextFormField(
                  controller: _nomorWaController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Kontak WhatsApp *',
                    hintText: 'Contoh: 081234567890',
                    prefixIcon: Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nomor WhatsApp wajib diisi';
                    }

                    if (value.trim().length < 9) {
                      return 'Nomor telepon terlalu pendek';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // 4. ALAMAT PELANGGAN
                TextFormField(
                  controller: _alamatController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Domisili / Pengantaran *',
                    hintText: 'Masukkan alamat lengkap pelanggan',
                    prefixIcon: Icon(Icons.home_outlined),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Alamat pelanggan wajib diisi';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // 5. BAGIAN GPS
                Card(
                  elevation: 1,
                  color: const Color(0xFFFFE4EC),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: pinkMuda),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.location_on, color: pinkTua),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Titik Lokasi Pengantaran (GPS)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: teksPink,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        const Text(
                          'Ambil posisi saat ini jika Anda berada '
                          'di lokasi fisik rumah atau toko pelanggan.',
                          style: TextStyle(fontSize: 12, color: teksPink),
                        ),

                        const SizedBox(height: 12),

                        // Tombol mengambil koordinat GPS
                        ElevatedButton.icon(
                          onPressed: _isLoadingGps ? null : _ambilKoordinatGps,
                          icon: _isLoadingGps
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.my_location),
                          label: Text(
                            _isLoadingGps
                                ? 'Mengunci Koordinat GPS...'
                                : 'Ambil Koordinat GPS Saat Ini',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: pinkTua,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Input Latitude dan Longitude
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _latitudeController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Latitude',
                                  hintText: '-3.298280',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                              ),
                            ),

                            const SizedBox(width: 10),

                            Expanded(
                              child: TextFormField(
                                controller: _longitudeController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Longitude',
                                  hintText: '114.588820',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // TOMBOL SIMPAN
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _simpanPelanggan,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _isSaving
                          ? 'Menyimpan...'
                          : _isEdit
                          ? 'PERBARUI DATA PELANGGAN'
                          : 'SIMPAN PELANGGAN BARU',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pinkTua,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: pinkMuda,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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
