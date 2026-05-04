import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/image_url.dart';

class VehicleCard extends StatelessWidget {
  final Map<String, dynamic> vehicle;
  final VoidCallback onTap;

  const VehicleCard({super.key, required this.vehicle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final brand = vehicle['brand'] ?? '';
    final model = vehicle['model'] ?? '';
    final name = '$brand $model';

    final price = double.tryParse(vehicle['price_per_day'].toString()) ?? 0;
    final formattedPrice = NumberFormat.decimalPattern('id').format(price);

    final status = (vehicle['status'] ?? '').toString().toUpperCase();

    // Support averageRating or average_rating from API
    final ratingRaw =
        double.tryParse(
          vehicle['averageRating']?.toString() ??
              vehicle['average_rating']?.toString() ??
              '0',
        ) ??
        0.0;
    final rating = ratingRaw.toStringAsFixed(1);

    final imageUrl = vehicle['image_url'];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              child: buildVehicleImage(
                imageUrl,
                height: 120,
                width: double.infinity,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                name.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF16212C),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Rp $formattedPrice/hari',
              style: const TextStyle(
                color: Color(0xFF4D5B68),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              status,
              style: TextStyle(
                color:
                    status == 'AVAILABLE'
                        ? const Color(0xFF1F6FEB)
                        : const Color(0xFFD64545),
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 16),
                const SizedBox(width: 4),
                Text(
                  '$rating / 5',
                  style: const TextStyle(
                    color: Color(0xFF16212C),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
