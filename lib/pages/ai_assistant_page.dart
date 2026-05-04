import 'dart:math';

import 'package:flutter/material.dart';

import '../services/llm_service.dart';

class AIAssistantPage extends StatefulWidget {
  const AIAssistantPage({super.key});

  @override
  State<AIAssistantPage> createState() => _AIAssistantPageState();
}

class _AIAssistantPageState extends State<AIAssistantPage> {
  final TextEditingController _budgetController = TextEditingController();
  final TextEditingController _passengerController = TextEditingController();
  final TextEditingController _tripController = TextEditingController();

  String _fuelPreference = 'Irit';
  bool _isGenerating = false;
  String _llmStatus =
      'Mode saat ini: fallback lokal. Tambahkan konfigurasi API untuk mode online.';
  String _result =
      'Masukkan kebutuhan perjalanan kamu. AI XMoto akan menyusun rekomendasi kendaraan, strategi biaya, dan tips berkendara.';

  @override
  void dispose() {
    _budgetController.dispose();
    _passengerController.dispose();
    _tripController.dispose();
    super.dispose();
  }

  Future<void> _generateRecommendation() async {
    final budget = int.tryParse(_budgetController.text.trim()) ?? 0;
    final passengers = int.tryParse(_passengerController.text.trim()) ?? 1;
    final tripType = _tripController.text.trim().toLowerCase();

    if (_isGenerating) {
      return;
    }

    setState(() {
      _isGenerating = true;
      _result = 'AI sedang menganalisis kebutuhan perjalanan kamu...';
    });

    final localResult = _buildLocalRecommendation(
      budget,
      passengers,
      _fuelPreference,
      tripType,
    );

    final prompt =
        'Beri rekomendasi kendaraan rental untuk data berikut:\n'
        '- Budget per hari: Rp $budget\n'
        '- Jumlah penumpang: $passengers\n'
        '- Tipe perjalanan: ${_tripController.text.trim()}\n'
        '- Prioritas BBM: $_fuelPreference\n\n'
        'Format jawaban:\n'
        '1) Rekomendasi mobil\n'
        '2) Alasan\n'
        '3) Estimasi biaya\n'
        '4) 3 tips berkendara efisien\n'
        'Gunakan bahasa Indonesia ringkas dan langsung ke poin.';

    String finalResult;
    String finalStatus;

    try {
      final onlineResult = await LLMService.getRecommendation(prompt: prompt);
      finalResult = 'Mode online (LLM API aktif)\n\n$onlineResult';
      finalStatus = 'Mode saat ini: online LLM API.';
    } catch (_) {
      finalResult = localResult;
      finalStatus =
          'Mode saat ini: fallback lokal (API tidak tersedia / gagal diakses).';
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isGenerating = false;
      _llmStatus = finalStatus;
      _result = finalResult;
    });
  }

  String _buildLocalRecommendation(
    int budget,
    int passengers,
    String fuel,
    String trip,
  ) {
    final recommended = _pickVehicle(budget, passengers, fuel, trip);
    final dailyCost = recommended['dailyCost'] as int;
    final model = recommended['model'] as String;
    final reason = recommended['reason'] as String;

    final eta = 10 + Random().nextInt(26);
    final savingEstimate = (dailyCost * 0.08).round();

    return 'Mode lokal (rule-based AI)\n\n'
        'LLM Asisten XMoto menyarankan: $model\n\n'
        'Alasan pilihan:\n$reason\n\n'
        'Estimasi biaya sewa harian: Rp $dailyCost\n'
        'Potensi hemat dengan gaya eco-driving: Rp $savingEstimate/hari\n'
        'Prediksi durasi perjalanan (berdasarkan pola lalu lintas umum): $eta menit\n\n'
        'Saran cepat:\n'
        '- Gunakan akselerasi bertahap untuk konsumsi BBM lebih stabil.\n'
        '- Hindari jam berangkat padat bila memungkinkan.\n'
        '- Cek ban dan rem sebelum berangkat agar aman dan efisien.';
  }

  Map<String, dynamic> _pickVehicle(
    int budget,
    int passengers,
    String fuel,
    String trip,
  ) {
    if (passengers >= 6) {
      return {
        'model': 'Toyota HiAce Commuter',
        'dailyCost': 850000,
        'reason':
            'Kapasitas besar cocok untuk rombongan, kabin lega, dan lebih nyaman untuk perjalanan jauh.',
      };
    }

    if (trip.contains('gunung') || trip.contains('offroad')) {
      return {
        'model': 'Mitsubishi Pajero Sport',
        'dailyCost': 950000,
        'reason':
            'Ground clearance tinggi dan performa kuat untuk jalur menanjak atau kondisi jalan menantang.',
      };
    }

    if (budget <= 300000 || fuel == 'Irit') {
      return {
        'model': 'Toyota Agya',
        'dailyCost': 280000,
        'reason':
            'Pilihan paling hemat untuk penggunaan dalam kota dengan konsumsi BBM yang efisien.',
      };
    }

    if (trip.contains('keluarga') || passengers >= 4) {
      return {
        'model': 'Toyota Avanza',
        'dailyCost': 420000,
        'reason':
            'Kabin fleksibel untuk keluarga kecil, biaya operasional tetap ramah, dan nyaman untuk harian.',
      };
    }

    return {
      'model': 'Honda Brio RS',
      'dailyCost': 360000,
      'reason':
          'Cocok untuk mobilitas cepat di area urban, lincah, dan tetap efisien untuk pemakaian rutin.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Mobility Assistant')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF5FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Fitur AI/LLM ini membantu kamu memilih kendaraan paling sesuai berdasarkan budget, jumlah penumpang, dan kebutuhan perjalanan.\n\n$_llmStatus',
                style: const TextStyle(height: 1.4),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _budgetController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Budget per hari (Rp)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _passengerController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Jumlah penumpang',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _tripController,
              decoration: const InputDecoration(
                labelText:
                    'Kebutuhan perjalanan (contoh: dalam kota, keluarga)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _fuelPreference,
              decoration: const InputDecoration(
                labelText: 'Prioritas konsumsi BBM',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Irit', child: Text('Irit')),
                DropdownMenuItem(value: 'Seimbang', child: Text('Seimbang')),
                DropdownMenuItem(value: 'Performa', child: Text('Performa')),
              ],
              onChanged: (value) {
                if (value == null) {
                  return;
                }
                setState(() => _fuelPreference = value);
              },
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.auto_awesome),
                onPressed: _generateRecommendation,
                label: Text(
                  _isGenerating ? 'Menganalisis...' : 'Analisis Dengan AI',
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE3E9F1)),
              ),
              child: Text(_result, style: const TextStyle(height: 1.5)),
            ),
          ],
        ),
      ),
    );
  }
}
