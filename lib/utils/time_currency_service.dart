import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class CurrencyExchangeService {
  static const String _apiUrl = 'https://open.er-api.com/v6/latest/';
  static Map<String, double> _cachedRates = {};
  static String _cachedBaseCurrency = '';

  /// Fetch exchange rates from a base currency
  static Future<Map<String, double>> getExchangeRates(
    String baseCurrency,
  ) async {
    // Return cached rates if available and for same base currency
    if (_cachedRates.isNotEmpty && _cachedBaseCurrency == baseCurrency) {
      return _cachedRates;
    }

    try {
      final response = await http.get(Uri.parse('$_apiUrl$baseCurrency'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final rates = Map<String, double>.from(
          (data['rates'] as Map).cast<String, dynamic>().map(
            (k, v) => MapEntry(k, (v as num).toDouble()),
          ),
        );
        _cachedRates = rates;
        _cachedBaseCurrency = baseCurrency;
        return rates;
      }
    } catch (e) {
      // Silently fail
    }
    return {};
  }

  /// Convert amount from one currency to another
  static Future<double?> convertCurrency(
    double amount,
    String fromCurrency,
    String toCurrency,
  ) async {
    if (fromCurrency == toCurrency) return amount;

    try {
      final rates = await getExchangeRates(fromCurrency);
      if (rates.containsKey(toCurrency)) {
        return amount * rates[toCurrency]!;
      }
    } catch (e) {
      // Silently fail
    }
    return null;
  }

  /// Format currency with proper locale
  static String formatCurrency(
    double amount,
    String currencyCode, {
    int decimalDigits = 2,
  }) {
    try {
      final formatter = NumberFormat.currency(
        symbol: _getCurrencySymbol(currencyCode),
        decimalDigits: decimalDigits,
      );
      return formatter.format(amount);
    } catch (e) {
      return '$currencyCode ${amount.toStringAsFixed(decimalDigits)}';
    }
  }

  /// Get currency symbol
  static String _getCurrencySymbol(String currencyCode) {
    const Map<String, String> symbols = {
      'IDR': 'Rp',
      'USD': '\$',
      'SGD': 'S\$',
      'AUD': 'A\$',
      'GBP': '£',
      'JPY': '¥',
      'EUR': '€',
      'CNY': '¥',
      'INR': '₹',
      'THB': '฿',
      'MYR': 'RM',
      'PHP': '₱',
      'VND': '₫',
      'KRW': '₩',
      'HKD': 'HK\$',
      'NZD': 'NZ\$',
      'CAD': 'C\$',
      'CHF': 'CHF',
      'SEK': 'kr',
      'NOK': 'kr',
    };
    return symbols[currencyCode] ?? currencyCode;
  }

  /// Get all available currencies for payment
  static List<String> getAvailableCurrencies() {
    return [
      'IDR',
      'USD',
      'SGD',
      'AUD',
      'GBP',
      'JPY',
      'EUR',
      'CNY',
      'INR',
      'THB',
      'MYR',
      'PHP',
      'VND',
      'KRW',
      'HKD',
      'NZD',
      'CAD',
      'CHF',
      'SEK',
      'NOK',
    ];
  }
}

class RentalTimeService {
  /// Calculate rental duration in days
  static int calculateRentalDays(DateTime startDate, DateTime endDate) {
    return endDate.difference(startDate).inDays + 1;
  }

  /// Calculate price with per-day rate
  static int calculateTotalPrice(
    int dailyRate,
    DateTime startDate,
    DateTime endDate,
  ) {
    final days = calculateRentalDays(startDate, endDate);
    return dailyRate * days;
  }

  /// Format date range nicely
  static String formatDateRange(DateTime startDate, DateTime endDate) {
    final formatter = DateFormat('d MMM yyyy');
    final startStr = formatter.format(startDate);
    final endStr = formatter.format(endDate);
    final days = calculateRentalDays(startDate, endDate);
    return '$startStr - $endStr ($days hari)';
  }

  /// Get timezone offset display for location
  static String getTimezoneDisplay(double longitude) {
    // Rough calculation: 15 degrees = 1 hour
    final offset = (longitude / 15).round();
    final sign = offset >= 0 ? '+' : '';
    return 'UTC$sign$offset';
  }

  /// Check if rental crosses multiple timezones (for display)
  static bool crossesTimeZone(double startLong, double endLong) {
    return (endLong - startLong).abs() > 15;
  }
}
