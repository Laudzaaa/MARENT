import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

class CoinService {
  static const String _coinKey = 'marent_user_coins';

  static Future<String> _resolveCoinKey() async {
    final user = await AuthService.getCurrentUser();
    final userId = user?['id']?.toString();
    if (userId == null || userId.isEmpty) {
      return _coinKey;
    }
    return '${_coinKey}_$userId';
  }

  static Future<int> getCoins() async {
    final prefs = await SharedPreferences.getInstance();
    final key = await _resolveCoinKey();
    return prefs.getInt(key) ?? 0;
  }

  static Future<int> addCoins(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    final key = await _resolveCoinKey();
    final current = prefs.getInt(key) ?? 0;
    final updated = current + amount;
    await prefs.setInt(key, updated);
    return updated;
  }

  static Future<bool> consumeCoin() async {
    final prefs = await SharedPreferences.getInstance();
    final key = await _resolveCoinKey();
    final current = prefs.getInt(key) ?? 0;
    if (current <= 0) {
      return false;
    }

    await prefs.setInt(key, current - 1);
    return true;
  }
}
