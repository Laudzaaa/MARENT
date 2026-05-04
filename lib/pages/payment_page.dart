import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import '../services/auth_service.dart';
import '../services/coin_service.dart';
import '../services/voucher_service.dart';
import '../services/notification_service.dart';
import '../utils/image_url.dart';
import '../utils/location_currency_helper.dart';
import '../utils/time_currency_service.dart';
import '../utils/app_colors.dart';

class PaymentPage extends StatefulWidget {
  final Map<String, dynamic> vehicle;
  final DateTime startDate;
  final DateTime endDate;
  final int totalPrice;
  final LatLng? rentalLocation;
  final String? rentalAddress;
  final TimeOfDay? rentalStartTime;
  final TimeOfDay? rentalEndTime;

  const PaymentPage({
    super.key,
    required this.vehicle,
    required this.startDate,
    required this.endDate,
    required this.totalPrice,
    this.rentalLocation,
    this.rentalAddress,
    this.rentalStartTime,
    this.rentalEndTime,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final TextEditingController paymentController = TextEditingController();
  String selectedMethod = 'transfer';
  bool isValidAmount = false;
  int _discountPercent = 0;
  String? _appliedVoucherCode;
  String _selectedVoucherCode = '';
  List<Map<String, dynamic>> _activeVouchers = [];

  // LBS + Currency + Time integration
  String _selectedCurrency = 'IDR';
  String _userLocation = 'Mendeteksi lokasi...';
  double _convertedPrice = 0;
  bool _isLoadingLocation = true;
  String _rentalDuration = '';

  // Biometric authentication
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isBiometricAvailable = false;

  bool _isSuccessStatus(int code) {
    return code == 200 || code == 201;
  }

  int get _finalPrice {
    final discount = (widget.totalPrice * _discountPercent / 100).round();
    return widget.totalPrice - discount;
  }

  @override
  void initState() {
    super.initState();
    _loadVouchers();
    _initializeLocation();
    _initializeCurrency();
    _calculateRentalDuration();
    _checkBiometricAvailability();
  }

  Future<void> _checkBiometricAvailability() async {
    try {
      final isDeviceSupported = await _localAuth.canCheckBiometrics;

      if (isDeviceSupported) {
        setState(() {
          _isBiometricAvailable = true;
        });
      }
    } catch (e) {
      debugPrint('Error checking biometric: $e');
    }
  }

  Future<bool> _authenticateWithBiometric() async {
    try {
      if (!_isBiometricAvailable) {
        return false;
      }

      final isAuthenticated = await _localAuth.authenticate(
        localizedReason: 'Gunakan biometrik Anda untuk konfirmasi pembayaran',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      return isAuthenticated;
    } catch (e) {
      debugPrint('Error authenticating: $e');
      return false;
    }
  }

  Future<void> _initializeLocation() async {
    try {
      // Use location from rental form if provided
      LatLng? location = widget.rentalLocation;
      var address = widget.rentalAddress ?? 'Lokasi tidak tersedia';

      // If not provided from rental form, try to auto-detect
      location ??= await LocationCurrencyHelper.getCurrentLocation();

      if (location != null && mounted) {
        // If we auto-detected, get the address
        if (widget.rentalAddress == null) {
          address = await LocationCurrencyHelper.getAddressFromLocation(
            location,
          );
        }

        final countryCode =
            await LocationCurrencyHelper.getCountryCodeFromLocation(location);

        setState(() {
          _userLocation = address;
          _isLoadingLocation = false;
        });

        // Set default currency based on location
        if (countryCode != null &&
            LocationCurrencyHelper.countryToCurrency.containsKey(countryCode)) {
          setState(() {
            _selectedCurrency =
                LocationCurrencyHelper.countryToCurrency[countryCode]!;
          });
        }
      } else {
        // Location failed or not provided
        if (mounted) {
          setState(() {
            _userLocation = address;
            _isLoadingLocation = false;
            _selectedCurrency = 'IDR';
          });
        }
      }
    } catch (e) {
      // Silently fail
      if (mounted) {
        setState(() {
          _userLocation = 'Error mendeteksi lokasi';
          _isLoadingLocation = false;
        });
      }
    }
  }

  Future<void> _initializeCurrency() async {
    try {
      // Load user's last selected currency preference
      final prefs = await SharedPreferences.getInstance();
      final savedCurrency = prefs.getString('selected_currency') ?? 'IDR';

      if (mounted) {
        setState(() {
          _selectedCurrency = savedCurrency;
        });
      }

      // Fetch exchange rates
      final rates = await CurrencyExchangeService.getExchangeRates('IDR');
      if (mounted && rates.isNotEmpty) {
        setState(() {
          _updateConvertedPrice();
        });
      }
    } catch (e) {
      // Silently fail
    }
  }

  void _calculateRentalDuration() {
    final formatted = RentalTimeService.formatDateRange(
      widget.startDate,
      widget.endDate,
    );
    setState(() {
      _rentalDuration = formatted;
    });
  }

  Future<void> _updateConvertedPrice() async {
    if (_selectedCurrency == 'IDR') {
      setState(() {
        _convertedPrice = _finalPrice.toDouble();
      });
      return;
    }

    final converted = await CurrencyExchangeService.convertCurrency(
      _finalPrice.toDouble(),
      'IDR',
      _selectedCurrency,
    );

    if (converted != null && mounted) {
      setState(() {
        _convertedPrice = converted;
      });
    }
  }

  Future<void> _loadVouchers() async {
    final vouchers = await VoucherService.getActiveVouchers();
    if (!mounted) {
      return;
    }
    setState(() => _activeVouchers = vouchers);
  }

  String _formatRupiah(int amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 0,
    );
    return formatter.format(amount);
  }

  String _formatCurrency(double amount, String currencyCode) {
    return CurrencyExchangeService.formatCurrency(
      amount,
      currencyCode,
      decimalDigits: 2,
    );
  }

  void _validateAmount(String value) {
    final entered = int.tryParse(value);
    setState(() {
      isValidAmount = entered != null && entered == _finalPrice;
    });
  }

  Future<void> _selectCurrency(String newCurrency) async {
    setState(() {
      _selectedCurrency = newCurrency;
    });

    // Save preference
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_currency', newCurrency);

    // Update converted price
    await _updateConvertedPrice();
  }

  void _applyVoucherCode(String inputCode) {
    Map<String, dynamic>? found;
    for (final voucher in _activeVouchers) {
      if ((voucher['code']?.toString().toUpperCase() ?? '') == inputCode) {
        found = voucher;
        break;
      }
    }

    if (found == null) {
      _discountPercent = 0;
      _appliedVoucherCode = null;
      _selectedVoucherCode = '';
      isValidAmount =
          int.tryParse(paymentController.text.trim()) == _finalPrice;
      return;
    }

    final percent = int.tryParse(found['discountPercent'].toString()) ?? 0;
    setState(() {
      _discountPercent = percent;
      _appliedVoucherCode = inputCode;
      _selectedVoucherCode = inputCode;
      isValidAmount =
          int.tryParse(paymentController.text.trim()) == _finalPrice;
    });
  }

  Future<void> _submitTransaction() async {
    final token = await AuthService.getToken();
    final locationData = widget.rentalLocation;
    final startTime = widget.rentalStartTime;
    final endTime = widget.rentalEndTime;

    final rentalResponse = await http.post(
      Uri.parse(
        'https://backend-projectakhir-122089089856.us-central1.run.app/api/rentals',
      ),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        "vehicle_id": widget.vehicle['id'],
        "start_date": widget.startDate.toIso8601String().substring(0, 10),
        "end_date": widget.endDate.toIso8601String().substring(0, 10),
        "total_price": _finalPrice,
        "location_lat": locationData?.latitude,
        "location_lng": locationData?.longitude,
        "location_address": widget.rentalAddress ?? _userLocation,
        "start_time":
            startTime == null
                ? null
                : '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}',
        "end_time":
            endTime == null
                ? null
                : '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}',
      }),
    );

    if (_isSuccessStatus(rentalResponse.statusCode)) {
      final rentalData = jsonDecode(rentalResponse.body)['rental'];
      final rentalId = rentalData['id'];

      final paymentResponse = await http.post(
        Uri.parse(
          'https://backend-projectakhir-122089089856.us-central1.run.app/api/payments',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "rental_id": rentalId,
          "payment_method": selectedMethod,
          "amount": _finalPrice,
        }),
      );

      if (_isSuccessStatus(paymentResponse.statusCode)) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'rental_meta_${rentalId.toString()}',
          jsonEncode({
            'location_address': widget.rentalAddress ?? _userLocation,
            'location_lat': locationData?.latitude,
            'location_lng': locationData?.longitude,
            'start_time':
                startTime == null
                    ? null
                    : '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}',
            'end_time':
                endTime == null
                    ? null
                    : '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}',
          }),
        );

        if (_appliedVoucherCode != null) {
          await VoucherService.markVoucherUsed(_appliedVoucherCode!);
        }
        await CoinService.addCoins(1);
        await NotificationService.showThankYouRentalNotification(
          vehicleName: '${widget.vehicle['brand']} ${widget.vehicle['model']}',
        );
        if (!mounted) {
          return;
        }
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/riwayat',
          (route) => false,
        );
      } else {
        _showError("Gagal mencatat pembayaran.");
      }
    } else {
      _showError("Gagal menyimpan penyewaan.");
    }
  }

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            /// CUSTOMIZABLE: Dialog background color
            backgroundColor: AppColors.dialogBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              "Konfirmasi Pembayaran",

              /// CUSTOMIZABLE: Dialog title text color
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.dialogText,
              ),
            ),
            content: Text(
              "Apakah Anda yakin ingin melanjutkan pembayaran ini?",

              /// CUSTOMIZABLE: Dialog content text color
              style: TextStyle(color: AppColors.dialogText),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  "Batal",

                  /// CUSTOMIZABLE: Cancel button text color
                  style: TextStyle(color: AppColors.buttonSecondary),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  // Require biometric authentication before payment
                  if (_isBiometricAvailable) {
                    final isAuthenticated = await _authenticateWithBiometric();
                    if (isAuthenticated) {
                      _submitTransaction();
                    } else {
                      _showError(
                        'Autentikasi biometrik gagal. Pembayaran dibatalkan.',
                      );
                    }
                  } else {
                    _showError('Biometrik tidak tersedia di perangkat ini.');
                  }
                },
                style: ElevatedButton.styleFrom(
                  /// CUSTOMIZABLE: Payment button background color
                  backgroundColor: AppColors.buttonPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text(
                  "Bayar",

                  /// CUSTOMIZABLE: Payment button text color
                  style: TextStyle(color: AppColors.buttonText),
                ),
              ),
            ],
          ),
    );
  }

  void _showError(String message) {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            /// CUSTOMIZABLE: Error dialog background
            backgroundColor: AppColors.dialogBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              "Perhatian",

              /// CUSTOMIZABLE: Error dialog title color
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.dialogText,
              ),
            ),

            /// CUSTOMIZABLE: Error message text color
            content: Text(
              message,
              style: TextStyle(color: AppColors.dialogText),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  /// CUSTOMIZABLE: Error button background
                  backgroundColor: AppColors.buttonPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: Text(
                  "Kembali",

                  /// CUSTOMIZABLE: Error button text color
                  style: TextStyle(color: AppColors.buttonText),
                ),
              ),
            ],
          ),
    );
  }

  @override
  void dispose() {
    paymentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          /// CUSTOMIZABLE: Page background color
          Container(decoration: BoxDecoration(color: AppColors.pageBackground)),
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
                      "Pembayaran",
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
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Kendaraan
                        Card(
                          /// CUSTOMIZABLE: Vehicle card background color
                          color: AppColors.cardBackground,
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
                                  widget.vehicle['image_url'],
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
                                        "${widget.vehicle['brand']} ${widget.vehicle['model']}",
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,

                                          /// CUSTOMIZABLE: Vehicle name text color
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "${_formatRupiah(int.tryParse(widget.vehicle['price_per_day'].toString()) ?? 0)} / hari",
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,

                                          /// CUSTOMIZABLE: Vehicle price text color
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Lokasi & Mata Uang (LBS Integration)
                        Card(
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Location Info
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      color: Color(0xFF00A152),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Lokasi Anda",
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (_isLoadingLocation)
                                  const SizedBox(
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  Text(
                                    _userLocation,
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.black87,
                                    ),
                                  ),
                                const SizedBox(height: 16),
                                const Divider(),
                                const SizedBox(height: 8),

                                // Currency Selection
                                Text(
                                  "Pilih Mata Uang",
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFF9F9F9),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  child: DropdownButton<String>(
                                    value: _selectedCurrency,
                                    isExpanded: true,
                                    underline: const SizedBox(),
                                    items:
                                        CurrencyExchangeService.getAvailableCurrencies()
                                            .map((currency) {
                                              return DropdownMenuItem<String>(
                                                value: currency,
                                                child: Row(
                                                  children: [
                                                    Text(
                                                      LocationCurrencyHelper.getCurrencyFlag(
                                                        currency,
                                                      ),
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      currency,
                                                      style:
                                                          GoogleFonts.poppins(
                                                            fontSize: 13,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            })
                                            .toList(),
                                    onChanged: (value) {
                                      if (value != null) {
                                        _selectCurrency(value);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Price in selected currency
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    /// CUSTOMIZABLE: Currency display card background
                                    color: AppColors.pageBackground,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      /// CUSTOMIZABLE: Currency display card border
                                      color: AppColors.infoColor,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "Harga dalam $_selectedCurrency:",
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,

                                          /// CUSTOMIZABLE: Currency info text color
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        _formatCurrency(
                                          _convertedPrice,
                                          _selectedCurrency,
                                        ),
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,

                                          /// CUSTOMIZABLE: Currency price text color
                                          color: AppColors.infoColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Informasi Sewa (Updated with rental duration)
                        Card(
                          /// CUSTOMIZABLE: Rental info card background
                          color: AppColors.cardBackground,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today,

                                      /// CUSTOMIZABLE: Calendar icon color
                                      color: AppColors.iconLocation,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Durasi Penyewaan",
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,

                                        /// CUSTOMIZABLE: Rental duration label text color
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _rentalDuration,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,

                                    /// CUSTOMIZABLE: Rental duration text color
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Rental Time Display
                                if (widget.rentalStartTime != null)
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Jam Penyewaan',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,

                                          /// CUSTOMIZABLE: Time label text color
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.access_time,
                                                  size: 14,

                                                  /// CUSTOMIZABLE: Start time icon color
                                                  color: AppColors.iconTime,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Mulai: ${widget.rentalStartTime?.format(context) ?? "08:00"}',
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 12,

                                                    /// CUSTOMIZABLE: Start time text color
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Expanded(
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.access_time,
                                                  size: 14,

                                                  /// CUSTOMIZABLE: End time icon color
                                                  color: AppColors.iconTime,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Selesai: ${widget.rentalEndTime?.format(context) ?? "17:00"}',
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 12,

                                                    /// CUSTOMIZABLE: End time text color
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                  ),
                                Divider(
                                  /// CUSTOMIZABLE: Price divider color
                                  color: AppColors.dividerColor,
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Subtotal (IDR):",
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600,

                                        /// CUSTOMIZABLE: Subtotal label text color
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      _formatRupiah(widget.totalPrice),
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,

                                        /// CUSTOMIZABLE: Subtotal amount text color
                                        color: AppColors.buttonPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Diskon Voucher:",
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600,

                                        /// CUSTOMIZABLE: Discount label text color
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      '$_discountPercent%',
                                      style: GoogleFonts.poppins(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,

                                        /// CUSTOMIZABLE: Discount amount text color
                                        color: AppColors.infoColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Total (IDR):",
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w700,

                                        /// CUSTOMIZABLE: Total label text color
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      _formatRupiah(_finalPrice),
                                      style: GoogleFonts.poppins(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,

                                        /// CUSTOMIZABLE: Total amount text color (IDR)
                                        color: AppColors.successColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Total ($_selectedCurrency):",
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w700,

                                        /// CUSTOMIZABLE: Total label (converted) text color
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      _formatCurrency(
                                        _convertedPrice,
                                        _selectedCurrency,
                                      ),
                                      style: GoogleFonts.poppins(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,

                                        /// CUSTOMIZABLE: Total amount (converted) text color
                                        color: AppColors.infoColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        Text(
                          "Voucher Mini Game (Opsional):",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,

                            /// CUSTOMIZABLE: Voucher label text color
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            /// CUSTOMIZABLE: Voucher dropdown background
                            color: AppColors.cardBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              /// CUSTOMIZABLE: Voucher dropdown border
                              color: AppColors.borderColor,
                            ),
                          ),
                          child: DropdownButton<String>(
                            value: _selectedVoucherCode,
                            isExpanded: true,
                            underline: const SizedBox(),
                            items: [
                              const DropdownMenuItem<String>(
                                value: '',
                                child: Text('Tanpa voucher'),
                              ),
                              ..._activeVouchers.map((voucher) {
                                final code = voucher['code']?.toString() ?? '';
                                final discount =
                                    voucher['discountPercent']?.toString() ??
                                    '0';
                                return DropdownMenuItem<String>(
                                  value: code.toUpperCase(),
                                  child: Text('$code ($discount%)'),
                                );
                              }),
                            ],
                            onChanged: (value) {
                              if (value == null || value.isEmpty) {
                                setState(() {
                                  _selectedVoucherCode = '';
                                  _discountPercent = 0;
                                  _appliedVoucherCode = null;
                                  isValidAmount =
                                      int.tryParse(
                                        paymentController.text.trim(),
                                      ) ==
                                      _finalPrice;
                                });
                                return;
                              }

                              _applyVoucherCode(value.toUpperCase());
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (_activeVouchers.isNotEmpty)
                          Text(
                            'Voucher aktif: ${_activeVouchers.map((e) => '${e['code']} (${e['discountPercent']}%)').join(', ')}',
                            style: GoogleFonts.poppins(
                              fontSize: 12,

                              /// CUSTOMIZABLE: Active voucher text color
                              color: AppColors.textSecondary,
                            ),
                          )
                        else
                          Text(
                            'Belum ada voucher. Mainkan mini game untuk mendapatkan voucher.',
                            style: GoogleFonts.poppins(
                              fontSize: 12,

                              /// CUSTOMIZABLE: No voucher text color
                              color: AppColors.textSecondary,
                            ),
                          ),
                        const SizedBox(height: 20),
                        // Input pembayaran
                        Text(
                          "Masukkan Nominal Pembayaran (IDR):",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,

                            /// CUSTOMIZABLE: Payment input label text color
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: paymentController,
                          keyboardType: TextInputType.number,

                          /// CUSTOMIZABLE: Payment input text color
                          style: GoogleFonts.poppins(
                            color: AppColors.textPrimary,
                          ),
                          onChanged: _validateAmount,
                          decoration: InputDecoration(
                            filled: true,

                            /// CUSTOMIZABLE: Payment input field background
                            fillColor: AppColors.textFieldBackground,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                /// CUSTOMIZABLE: Payment input field border
                                color: AppColors.textFieldBorder,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                /// CUSTOMIZABLE: Payment input focused border
                                color: AppColors.textFieldFocusedBorder,
                                width: 2,
                              ),
                            ),
                            hintText: "Contoh: $_finalPrice",
                            helperText:
                                "Nilai yang dikonversi: ${_formatCurrency(_convertedPrice, _selectedCurrency)}",
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Dropdown metode pembayaran
                        Text(
                          "Pilih Metode Pembayaran:",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,

                            /// CUSTOMIZABLE: Payment method label text color
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            /// CUSTOMIZABLE: Payment method dropdown background
                            color: AppColors.cardBackground,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              /// CUSTOMIZABLE: Payment method dropdown border
                              color: AppColors.borderColor,
                            ),
                          ),
                          child: DropdownButton<String>(
                            value: selectedMethod,
                            isExpanded: true,
                            underline: const SizedBox(),
                            items: const [
                              DropdownMenuItem(
                                value: 'cash',
                                child: Text('Cash'),
                              ),
                              DropdownMenuItem(
                                value: 'transfer',
                                child: Text('Transfer'),
                              ),
                              DropdownMenuItem(
                                value: 'ewallet',
                                child: Text('E-Wallet'),
                              ),
                            ],
                            onChanged: (value) {
                              setState(() => selectedMethod = value!);
                            },
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Tombol Bayar
                        Center(
                          child: ElevatedButton(
                            onPressed:
                                isValidAmount ? _showConfirmationDialog : null,
                            style: ElevatedButton.styleFrom(
                              /// CUSTOMIZABLE: Pay button background
                              backgroundColor: AppColors.buttonPrimary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 40,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),

                              /// CUSTOMIZABLE: Pay button text color
                              foregroundColor: AppColors.buttonText,

                              /// CUSTOMIZABLE: Pay button disabled background
                              disabledBackgroundColor: AppColors.buttonDisabled,
                            ),
                            child: Text(
                              "Bayar",
                              style: GoogleFonts.poppins(
                                /// CUSTOMIZABLE: Pay button text style color
                                color: AppColors.buttonText,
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
