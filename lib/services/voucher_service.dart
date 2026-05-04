import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class VoucherService {
  static const String _storageKey = 'marent_vouchers';

  static Future<void> saveVoucher({
    required String code,
    required int discountPercent,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final vouchers = await getVouchers();

      vouchers.insert(0, {
        'code': code,
        'discountPercent': discountPercent,
        'isUsed': false,
        'createdAt': DateTime.now().toIso8601String(),
      });

      await prefs.setString(_storageKey, jsonEncode(vouchers));
    } catch (e) {
      print('VoucherService.saveVoucher error: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getVouchers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        return [];
      }

      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return [];
      }

      final vouchers = <Map<String, dynamic>>[];
      for (final item in decoded) {
        if (item is! Map) {
          continue;
        }

        final voucher = Map<String, dynamic>.from(item as Map);
        vouchers.add({
          'code': voucher['code']?.toString() ?? '',
          'discountPercent':
              int.tryParse(voucher['discountPercent'].toString()) ?? 0,
          'isUsed': voucher['isUsed'] == true,
          'createdAt': voucher['createdAt']?.toString() ?? '',
        });
      }

      return vouchers;
    } catch (e) {
      print('VoucherService.getVouchers error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getActiveVouchers() async {
    final vouchers = await getVouchers();
    return vouchers.where((v) => v['isUsed'] != true).toList();
  }

  static Future<bool> markVoucherUsed(String code) async {
    final prefs = await SharedPreferences.getInstance();
    final vouchers = await getVouchers();

    var found = false;
    for (final voucher in vouchers) {
      if ((voucher['code']?.toString().toUpperCase() ?? '') ==
          code.toUpperCase()) {
        voucher['isUsed'] = true;
        found = true;
      }
    }

    if (found) {
      await prefs.setString(_storageKey, jsonEncode(vouchers));
    }
    return found;
  }
}
