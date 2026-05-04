import 'package:flutter/material.dart';

/// Color Configuration for XMotoCar App
/// Mudah untuk di-customize saat presentation
/// Cukup ubah nilai warna di class ini

class AppColors {
  // ========== PRIMARY COLORS ==========
  /// Main accent color (used for buttons, highlights)
  static const Color primaryOrange = Color.fromARGB(255, 255, 119, 0);

  // ========== BACKGROUND COLORS ==========
  /// Card background (Location & Currency info card, Price card, etc)
  static const Color cardBackground = Colors.white;

  /// Page background
  static const Color pageBackground = Colors.white;

  /// Bottom navigation background
  static const Color navBackground = Colors.white;

  // ========== TEXT INPUT / TEXT BOX COLORS ==========
  /// Text field background (Masukkan Nominal Pembayaran)
  static const Color textFieldBackground = Color.fromARGB(255, 241, 241, 241);

  /// Text field border color
  static const Color textFieldBorder = Color.fromARGB(255, 200, 200, 200);

  /// Text field focused border
  static const Color textFieldFocusedBorder = Color.fromARGB(255, 255, 119, 0);

  // ========== TEXT COLORS ==========
  /// Primary text color (headings, labels)
  static const Color textPrimary = Colors.black;

  /// Secondary text color (subtitles, descriptions)
  static const Color textSecondary = Color.fromARGB(255, 100, 100, 100);

  /// Text di button yang disabled
  static const Color textDisabled = Colors.grey;

  // ========== ALERT & DIALOG COLORS ==========
  /// Dialog background
  static const Color dialogBackground = Colors.white;

  /// Dialog text color
  static const Color dialogText = Colors.black;

  /// Error message color
  static const Color errorColor = Color.fromARGB(255, 244, 67, 54);

  /// Success message color
  static const Color successColor = Color.fromARGB(255, 76, 175, 80);

  /// Info/Loading color
  static const Color infoColor = Color.fromARGB(255, 33, 150, 243);

  // ========== BUTTON COLORS ==========
  /// Primary button background (Bayar, Confirm)
  static const Color buttonPrimary = Color.fromARGB(255, 255, 119, 0);

  /// Button text color
  static const Color buttonText = Colors.white;

  /// Secondary button background (Batal, Cancel)
  static const Color buttonSecondary = Colors.grey;

  /// Disabled button background
  static const Color buttonDisabled = Color.fromARGB(255, 189, 189, 189);

  // ========== ICON COLORS ==========
  /// Location icon color
  static const Color iconLocation = Color.fromARGB(255, 76, 175, 80); // Green

  /// Payment method icon color
  static const Color iconPayment = Color.fromARGB(255, 255, 119, 0); // Orange

  /// Time icon color
  static const Color iconTime = Color.fromARGB(
    255,
    255,
    152,
    0,
  ); // Light Orange

  /// Currency icon background
  static const Color iconCurrencyBg = Color.fromARGB(
    255,
    240,
    240,
    240,
  ); // Light Gray

  // ========== DIVIDER & BORDER COLORS ==========
  /// Divider line color
  static const Color dividerColor = Color.fromARGB(255, 220, 220, 220);

  /// Border color untuk cards
  static const Color borderColor = Color.fromARGB(255, 230, 230, 230);

  // ========== STATUS COLORS ==========
  /// Loading/Processing color
  static const Color loading = Color.fromARGB(255, 76, 175, 80);

  /// Found/Success color
  static const Color found = Color.fromARGB(255, 76, 175, 80);

  /// Error color
  static const Color errorStatus = Color.fromARGB(255, 244, 67, 54);

  /// Disabled/Inactive color
  static const Color inactive = Color.fromARGB(255, 189, 189, 189);
}
