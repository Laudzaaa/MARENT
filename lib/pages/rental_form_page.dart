import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import '../utils/image_url.dart';
import 'location_picker_page.dart';

class RentalFormPage extends StatefulWidget {
  const RentalFormPage({super.key});

  @override
  State<RentalFormPage> createState() => _RentalFormPageState();
}

class _RentalFormPageState extends State<RentalFormPage> {
  DateTime? startDate;
  DateTime? endDate;
  Map<String, dynamic>? vehicle;

  // Location and Time selection
  LatLng? selectedLocation;
  String selectedAddress = 'Pilih lokasi';
  TimeOfDay? selectedStartTime;
  TimeOfDay? selectedEndTime;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic>) {
      vehicle = args;
    }
  }

  Future<void> _selectDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          startDate = picked;
        } else {
          endDate = picked;
        }
      });
    }
  }

  Future<void> _selectTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          isStart
              ? (selectedStartTime ?? const TimeOfDay(hour: 08, minute: 0))
              : (selectedEndTime ?? const TimeOfDay(hour: 17, minute: 0)),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          selectedStartTime = picked;
        } else {
          selectedEndTime = picked;
        }
      });
    }
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder:
            (context) => LocationPickerPage(initialLocation: selectedLocation),
      ),
    );

    if (result != null) {
      setState(() {
        selectedLocation = result['location'] as LatLng?;
        selectedAddress = result['address'] as String? ?? 'Lokasi dipilih';
      });
    }
  }

  int _calculateTotalDays() {
    if (startDate == null || endDate == null) return 0;
    return endDate!.difference(startDate!).inDays + 1;
  }

  int _calculateTotalPrice() {
    final rawPrice = vehicle?['price_per_day'].toString() ?? '0';
    final pricePerDay = double.tryParse(rawPrice)?.round() ?? 0;
    return pricePerDay * _calculateTotalDays();
  }

  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  Widget _buildShopeeStyleDateBox(
    String label,
    DateTime? date,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 16),
        child: ListTile(
          leading: const Icon(Icons.date_range, color: Colors.blue),
          title: Text(
            label,
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54),
          ),
          subtitle: Text(
            date == null
                ? 'Pilih tanggal'
                : DateFormat('dd MMMM yyyy').format(date),
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: Color.fromARGB(255, 0, 0, 0),
          ),
        ),
      ),
    );
  }

  Widget _buildShopeeStyleTimeBox(
    String label,
    String description,
    TimeOfDay? time,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 16),
        child: ListTile(
          leading: const Icon(Icons.access_time, color: Colors.orange),
          title: Text(
            label,
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54),
          ),
          isThreeLine: true,
          dense: true,
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                description,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.black38,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                time == null ? 'Input Jam' : time.format(context),
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: time == null ? Colors.black38 : Colors.black,
                ),
              ),
            ],
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: Color.fromARGB(255, 0, 0, 0),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Container(decoration: const BoxDecoration(color: Color(0xFFF4F6F8))),
          Column(
            children: [
              const SizedBox(height: 50),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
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
                      "Sewa Kendaraan",
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF16212C),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child:
                    vehicle == null
                        ? const Center(
                          child: Text(
                            "Kendaraan tidak ditemukan",
                            style: TextStyle(color: Color(0xFF4D5B68)),
                          ),
                        )
                        : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Card(
                                  color: Colors.white,
                                  elevation: 4,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(16),
                                          bottomLeft: Radius.circular(16),
                                        ),
                                        child: buildVehicleImage(
                                          vehicle!['image_url'],
                                          width: 120,
                                          height: 100,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "${vehicle!['brand']} ${vehicle!['model']}",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.black,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                "${_formatRupiah(double.tryParse(vehicle!['price_per_day'].toString())?.toInt() ?? 0)} / hari",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 14,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),

                                _buildShopeeStyleDateBox(
                                  "Tanggal Pinjam",
                                  startDate,
                                  () => _selectDate(true),
                                ),
                                _buildShopeeStyleDateBox(
                                  "Tanggal Kembali",
                                  endDate,
                                  () => _selectDate(false),
                                ),

                                const SizedBox(height: 16),

                                // Location Picker
                                GestureDetector(
                                  onTap: _pickLocation,
                                  child: Card(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    color: Colors.white,
                                    margin: const EdgeInsets.only(bottom: 16),
                                    child: ListTile(
                                      leading: const Icon(
                                        Icons.location_on,
                                        color: Color(0xFF00A152),
                                      ),
                                      title: Text(
                                        'Lokasi Penyewaan',
                                        style: GoogleFonts.poppins(
                                          fontSize: 13,
                                          color: Colors.black54,
                                        ),
                                      ),
                                      subtitle: Text(
                                        selectedAddress,
                                        style: GoogleFonts.poppins(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: const Icon(
                                        Icons.arrow_forward_ios,
                                        size: 16,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                ),

                                _buildShopeeStyleTimeBox(
                                  'Jam Pengambilan (Pickup Time)',
                                  'Jam pelanggan mengambil kendaraan',
                                  selectedStartTime,
                                  () => _selectTime(true),
                                ),

                                _buildShopeeStyleTimeBox(
                                  'Jam Pengembalian (Dropoff Time)',
                                  'Jam pelanggan mengembalikan kendaraan',
                                  selectedEndTime,
                                  () => _selectTime(false),
                                ),

                                if (startDate != null && endDate != null)
                                  Card(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    color: Colors.white,
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "Total Hari",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 14,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              Text(
                                                "${_calculateTotalDays()} Hari",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const Divider(),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "Total Harga",
                                                style: GoogleFonts.poppins(
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.black,
                                                ),
                                              ),
                                              Text(
                                                _formatRupiah(
                                                  _calculateTotalPrice(),
                                                ),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: const Color(
                                                    0xFF1F6FEB,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                const SizedBox(height: 30),
                                Center(
                                  child: ElevatedButton(
                                    onPressed:
                                        (startDate != null &&
                                                endDate != null &&
                                                selectedLocation != null)
                                            ? () {
                                              Navigator.pushNamed(
                                                context,
                                                '/payment',
                                                arguments: {
                                                  'vehicle': vehicle,
                                                  'startDate': startDate,
                                                  'endDate': endDate,
                                                  'totalPrice':
                                                      _calculateTotalPrice(),
                                                  'rentalLocation':
                                                      selectedLocation,
                                                  'rentalAddress':
                                                      selectedAddress,
                                                  'rentalStartTime':
                                                      selectedStartTime,
                                                  'rentalEndTime':
                                                      selectedEndTime,
                                                },
                                              );
                                            }
                                            : null,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1F6FEB),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 40,
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                      foregroundColor: Colors.white,
                                      disabledBackgroundColor: Colors.grey,
                                    ),
                                    child: Text(
                                      "Lanjutkan",
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 40),
                              ],
                            ),
                          ),
                        ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
