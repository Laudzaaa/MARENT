import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/rental_service.dart';
import 'dart:convert'; // untuk jsonEncode
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../main.dart'; // agar bisa akses flutterLocalNotificationsPlugin & navigatorKey

class RiwayatSewaPage extends StatefulWidget {
  const RiwayatSewaPage({super.key});

  @override
  State<RiwayatSewaPage> createState() => _RiwayatSewaPageState();
}

class _RiwayatSewaPageState extends State<RiwayatSewaPage> {
  String selectedStatus = 'all';
  List rentals = [];
  List<int> reviewedRentalIds = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchAll();
  }

  Future<void> fetchAll() async {
    setState(() => isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final reviewed = prefs.getStringList('reviewed_rental_ids') ?? [];
    final notified = prefs.getStringList('notified_rental_ids') ?? [];

    final newData = await RentalService.fetchRentalHistory();

    setState(() {
      reviewedRentalIds = reviewed.map(int.parse).toList();
      rentals = newData;
      isLoading = false;
    });

    final newCompletedUnreviewed = newData.where(
      (r) =>
          r['status'] == 'completed' &&
          !reviewed.contains(r['id'].toString()) &&
          !notified.contains(r['id'].toString()),
    );

    if (newCompletedUnreviewed.isNotEmpty) {
      final rental = newCompletedUnreviewed.first;
      final payload = jsonEncode({
        'rental_id': rental['id'],
        'vehicle_id': rental['vehicle']['id'],
      });

      await flutterLocalNotificationsPlugin.show(
        0,
        'Terima kasih telah merental kendaraan!',
        'Jangan lupa untuk memberikan ulasan Anda di MaRent.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'rental_channel_id',
            'Rental Channel',
            channelDescription: 'Notifikasi status rental completed',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        payload: payload,
      );

      notified.add(rental['id'].toString());
      await prefs.setStringList('notified_rental_ids', notified);
    }
  }

  String formatRupiah(dynamic value) {
    final number = num.tryParse(value.toString()) ?? 0;
    return number
        .toStringAsFixed(0)
        .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.');
  }

  @override
  Widget build(BuildContext context) {
    final filteredRentals =
        selectedStatus == 'all'
            ? rentals
            : rentals.where((r) => r['status'] == selectedStatus).toList();

    int pendingReviews =
        rentals
            .where(
              (r) =>
                  r['status'] == 'completed' &&
                  !reviewedRentalIds.contains(r['id']),
            )
            .length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 84,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Color(0xFF16212C),
                    ),
                    onPressed:
                        () => Navigator.pushReplacementNamed(context, '/home'),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Riwayat Sewa',
                    style: GoogleFonts.poppins(
                      textStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF16212C),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Wrap(
                spacing: 12,
                children:
                    ['all', 'booked', 'completed', 'cancelled'].map((status) {
                      final isSelected = selectedStatus == status;
                      return ElevatedButton(
                        onPressed:
                            () => setState(() => selectedStatus = status),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              isSelected
                                  ? const Color(0xFF1F6FEB)
                                  : const Color(0xFFE0E6ED),
                          elevation: 0,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text(
                          status[0].toUpperCase() + status.substring(1),
                          style: GoogleFonts.poppins(fontSize: 14),
                        ),
                      );
                    }).toList(),
              ),
            ),
            Expanded(
              child:
                  isLoading
                      ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF1F6FEB),
                        ),
                      )
                      : filteredRentals.isEmpty
                      ? Center(
                        child: Text(
                          'Tidak ada riwayat sewa.',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF4D5B68),
                          ),
                        ),
                      )
                      : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: filteredRentals.length,
                        itemBuilder: (context, index) {
                          final rental = filteredRentals[index];
                          final hasReviewed = reviewedRentalIds.contains(
                            rental['id'],
                          );

                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "${rental['vehicle']['brand']} ${rental['vehicle']['model']}",
                                  style: GoogleFonts.poppins(
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Tanggal: ${rental['start_date']}  ->  ${rental['end_date']}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.black87,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  'Total: Rp${formatRupiah(rental['total_price'])}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.black87,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Status: ${rental['status']?.toUpperCase() ?? ''}',
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        rental['status'] == 'completed'
                                            ? Colors.green
                                            : rental['status'] == 'cancelled'
                                            ? Colors.red
                                            : Colors.orange,
                                  ),
                                ),
                                if (rental['status'] == 'completed' &&
                                    hasReviewed)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      'Sudah Diulas',
                                      style: GoogleFonts.poppins(
                                        color: Colors.green,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                if (rental['status'] == 'completed' &&
                                    !hasReviewed)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: ElevatedButton(
                                      onPressed: () {
                                        Navigator.pushNamed(
                                          context,
                                          '/berikan-ulasan',
                                          arguments: {
                                            'rental_id': rental['id'],
                                            'vehicle_id':
                                                rental['vehicle']['id'],
                                          },
                                        ).then((_) => fetchAll());
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blue,
                                      ),
                                      child: Text(
                                        'Berikan Ulasan',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 10,
              offset: Offset(0, -2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              icon: Icons.home,
              label: 'Beranda',
              isActive: false,
              onTap: () => Navigator.pushNamed(context, '/home'),
            ),
            _buildNavItem(
              icon: Icons.inventory_2,
              label: 'Produk',
              isActive: false,
              onTap: () => Navigator.pushNamed(context, '/produk'),
            ),
            _buildNavItem(
              icon: Icons.receipt_long,
              label: 'Riwayat',
              isActive: true,
              onTap: () {},
              badgeCount: pendingReviews,
            ),
            _buildNavItem(
              icon: Icons.payment,
              label: 'Transaksi',
              isActive: false,
              onTap: () => Navigator.pushNamed(context, '/transaksi'),
            ),
            _buildNavItem(
              icon: Icons.person,
              label: 'Profil',
              isActive: false,
              onTap: () => Navigator.pushNamed(context, '/profil'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Icon(
                icon,
                color:
                    isActive
                        ? const Color(0xFF1F6FEB)
                        : const Color(0xFF8D99A3),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color:
                  isActive ? const Color(0xFF1F6FEB) : const Color(0xFF8D99A3),
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
