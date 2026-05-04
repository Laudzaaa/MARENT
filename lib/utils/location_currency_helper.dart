import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart';

class LocationCurrencyHelper {
  /// Maps country code to default currency code
  static const Map<String, String> countryToCurrency = {
    'ID': 'IDR', // Indonesia
    'US': 'USD', // United States
    'SG': 'SGD', // Singapore
    'AU': 'AUD', // Australia
    'GB': 'GBP', // United Kingdom
    'JP': 'JPY', // Japan
    'CN': 'CNY', // China
    'IN': 'INR', // India
    'TH': 'THB', // Thailand
    'MY': 'MYR', // Malaysia
    'PH': 'PHP', // Philippines
    'VN': 'VND', // Vietnam
    'KR': 'KRW', // South Korea
    'HK': 'HKD', // Hong Kong
    'NZ': 'NZD', // New Zealand
    'CA': 'CAD', // Canada
    'EU': 'EUR', // Europe
    'CH': 'CHF', // Switzerland
    'SE': 'SEK', // Sweden
    'NO': 'NOK', // Norway
  };

  /// Get user's current location
  static Future<LatLng?> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }

      if (permission == LocationPermission.deniedForever) return null;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );
      return LatLng(position.latitude, position.longitude);
    } catch (e) {
      return null;
    }
  }

  /// Get country code from location coordinates
  static Future<String?> getCountryCodeFromLocation(LatLng location) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );
      if (placemarks.isNotEmpty) {
        return placemarks.first.isoCountryCode;
      }
    } catch (e) {
      // Silently fail and return null
    }
    return null;
  }

  /// Get address from location
  static Future<String> getAddressFromLocation(LatLng location) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        return '${place.locality}, ${place.administrativeArea}, ${place.isoCountryCode}';
      }
    } catch (e) {
      // Silently fail and return default
    }
    return 'Unknown Location';
  }

  /// Get default currency for user based on location
  static Future<String> getDefaultCurrencyForUser() async {
    try {
      final location = await getCurrentLocation();
      if (location == null) return 'USD'; // Default fallback

      final countryCode = await getCountryCodeFromLocation(location);
      if (countryCode == null) return 'USD';

      return countryToCurrency[countryCode] ?? 'USD';
    } catch (e) {
      return 'USD';
    }
  }

  /// Get timezone offset from location (for time feature)
  static Future<String> getTimezoneInfoFromLocation(LatLng location) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        // Return timezone info based on country
        return '${place.isoCountryCode} Time';
      }
    } catch (e) {
      // Silently fail
    }
    return 'Local Time';
  }

  /// Get all supported currencies
  static List<String> getAllCurrencies() {
    return countryToCurrency.values.toSet().toList()..sort();
  }

  /// Get currency flag emoji
  static String getCurrencyFlag(String currencyCode) {
    const Map<String, String> currencyFlags = {
      'IDR': '🇮🇩',
      'USD': '🇺🇸',
      'SGD': '🇸🇬',
      'AUD': '🇦🇺',
      'GBP': '🇬🇧',
      'JPY': '🇯🇵',
      'EUR': '🇪🇺',
      'CNY': '🇨🇳',
      'INR': '🇮🇳',
      'THB': '🇹🇭',
      'MYR': '🇲🇾',
      'PHP': '🇵🇭',
      'VND': '🇻🇳',
      'KRW': '🇰🇷',
      'HKD': '🇭🇰',
      'NZD': '🇳🇿',
      'CAD': '🇨🇦',
      'CHF': '🇨🇭',
      'SEK': '🇸🇪',
      'NOK': '🇳🇴',
    };
    return currencyFlags[currencyCode] ?? '💱';
  }
}
