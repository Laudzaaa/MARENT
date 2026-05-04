import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../services/saved_service.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/image_url.dart';

class SavedVehiclesPage extends StatefulWidget {
  const SavedVehiclesPage({super.key});

  @override
  State<SavedVehiclesPage> createState() => _SavedVehiclesPageState();
}

class _SavedVehiclesPageState extends State<SavedVehiclesPage> {
  List<Map<String, dynamic>> savedVehicles = [];
  bool isLoading = true;
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  double _lastTotalAcc = 0;
  DateTime? _lastShakeTime;
  bool _isProcessingShake = false;

  @override
  void initState() {
    super.initState();
    loadSavedVehicles();
    _accelerometerSubscription = accelerometerEvents.listen(
      _onAccelerometerEvent,
    );
  }

  Future<void> loadSavedVehicles() async {
    try {
      final data = await SavedService.getAllSavedVehicles();
      if (!mounted) return;
      setState(() {
        savedVehicles = List<Map<String, dynamic>>.from(data);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        savedVehicles = [];
        isLoading = false;
      });
    }
  }

  void _onAccelerometerEvent(AccelerometerEvent event) {
    final totalAcc = sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );
    final delta = (totalAcc - _lastTotalAcc).abs();
    final now = DateTime.now();

    if (delta > 18 && !_isProcessingShake) {
      final lastShake = _lastShakeTime;
      if (lastShake == null ||
          now.difference(lastShake) > const Duration(seconds: 2)) {
        _lastShakeTime = now;
        _confirmClearSavedVehicles();
      }
    }

    _lastTotalAcc = totalAcc;
  }

  Future<void> _confirmClearSavedVehicles() async {
    if (!mounted || _isProcessingShake) return;

    _isProcessingShake = true;
    final shouldClear = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text('Hapus semua tersimpan?'),
            content: const Text(
              'Shake terdeteksi. Semua kendaraan tersimpan akan dihapus dari daftar bookmark.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
    );

    if (!mounted) return;

    if (shouldClear == true) {
      await SavedService.clearAll();
      await loadSavedVehicles();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua kendaraan tersimpan sudah dihapus.'),
        ),
      );
    }

    _isProcessingShake = false;
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    super.dispose();
  }

  String formatRupiah(dynamic value) {
    final number = num.tryParse(value.toString()) ?? 0;
    return number
        .toStringAsFixed(2)
        .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background image
          Container(decoration: const BoxDecoration(color: Color(0xFFF4F6F8))),

          Column(
            children: [
              // Top AppBar custom
              Container(
                height: 84,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Color(0xFF16212C),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "Kendaraan Tersimpan",
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF16212C),
                      ),
                    ),
                  ],
                ),
              ),

              // Konten Utama
              Expanded(
                child:
                    isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: Text(
                                'Goyangkan HP untuk menghapus semua kendaraan tersimpan.',
                                style: GoogleFonts.poppins(
                                  color: const Color(0xFF4D5B68),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Expanded(
                              child:
                                  savedVehicles.isEmpty
                                      ? Center(
                                        child: Text(
                                          "Belum ada kendaraan yang disimpan.",
                                          style: GoogleFonts.poppins(
                                            color: const Color(0xFF4D5B68),
                                          ),
                                        ),
                                      )
                                      : ListView.builder(
                                        padding: const EdgeInsets.all(16),
                                        itemCount: savedVehicles.length,
                                        itemBuilder: (context, index) {
                                          final vehicle = savedVehicles[index];
                                          return GestureDetector(
                                            onTap: () {
                                              Navigator.pushNamed(
                                                context,
                                                '/vehicle-detail',
                                                arguments: {
                                                  'id': vehicle['id'],
                                                },
                                              );
                                            },
                                            child: Container(
                                              margin: const EdgeInsets.only(
                                                bottom: 16,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color.fromARGB(
                                                  248,
                                                  255,
                                                  255,
                                                  255,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                              child: Row(
                                                children: [
                                                  ClipRRect(
                                                    borderRadius:
                                                        const BorderRadius.only(
                                                          topLeft:
                                                              Radius.circular(
                                                                16,
                                                              ),
                                                          bottomLeft:
                                                              Radius.circular(
                                                                16,
                                                              ),
                                                        ),
                                                    child: buildVehicleImage(
                                                      vehicle['image_url'],
                                                      width: 100,
                                                      height: 80,
                                                      fallback: Container(
                                                        width: 100,
                                                        height: 80,
                                                        color: Colors.grey[300],
                                                        child: const Icon(
                                                          Icons.car_rental,
                                                          size: 32,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            vertical: 12,
                                                          ),
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            "${vehicle['brand']} ${vehicle['model']}",
                                                            style: GoogleFonts.poppins(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              fontSize: 16,
                                                              color:
                                                                  const Color.fromARGB(
                                                                    255,
                                                                    34,
                                                                    34,
                                                                    34,
                                                                  ),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            height: 4,
                                                          ),
                                                          Text(
                                                            "Rp${formatRupiah(vehicle['price_per_day'])} /hari",
                                                            style: GoogleFonts.poppins(
                                                              fontSize: 14,
                                                              color:
                                                                  Colors
                                                                      .grey[700],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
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
              ),
            ],
          ),
        ],
      ),
    );
  }
}
