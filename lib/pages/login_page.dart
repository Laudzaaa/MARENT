import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter/services.dart';
import '../utils/app_colors.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool isLoading = false;
  bool isPasswordVisible = false;
  bool isFormFilled = false;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  bool _hasSavedToken = false;

  @override
  void initState() {
    super.initState();
    emailController.addListener(_checkFormFilled);
    passwordController.addListener(_checkFormFilled);
    _initBiometrics();
  }

  Future<void> _initBiometrics() async {
    try {
      final supported = await AuthService.hasBiometricSupport();
      var enabled = await AuthService.isBiometricEnabled();
      final token = await AuthService.getToken();
      final hasToken = token != null && token.isNotEmpty;

      // If token is gone (logout/cleared storage), disable biometric flag so
      // user can be offered to enable it again after manual login.
      if (enabled && !hasToken) {
        await AuthService.setBiometricEnabled(false);
        enabled = false;
      }

      if (mounted)
        setState(() {
          _biometricAvailable = supported;
          _biometricEnabled = enabled;
          _hasSavedToken = hasToken;
        });
    } on PlatformException {
      if (mounted)
        setState(() {
          _biometricAvailable = false;
          _biometricEnabled = false;
          _hasSavedToken = false;
        });
    }
  }

  Future<void> _resetBiometricSetup() async {
    await AuthService.setBiometricEnabled(false);
    if (!mounted) return;
    setState(() {
      _biometricEnabled = false;
      _hasSavedToken = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Sidik jari direset. Login manual dulu untuk mengaktifkan lagi.',
        ),
      ),
    );
  }

  void _checkFormFilled() {
    final filled =
        emailController.text.isNotEmpty && passwordController.text.isNotEmpty;
    if (filled != isFormFilled) {
      setState(() => isFormFilled = filled);
    }
  }

  void showErrorDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    /// CUSTOMIZABLE: Error dialog header background
                    color: AppColors.errorColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Icon(
                    Icons.error_outline,

                    /// CUSTOMIZABLE: Error icon color
                    color: AppColors.buttonText,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Info',

                  /// CUSTOMIZABLE: Error dialog title text color
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,

                    /// CUSTOMIZABLE: Error dialog message text color
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      /// CUSTOMIZABLE: Error dialog button background
                      backgroundColor: AppColors.infoColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'KEMBALI',
                      style: TextStyle(
                        /// CUSTOMIZABLE: Error dialog button text color
                        color: AppColors.buttonText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
    );
  }

  Future<void> handleLogin() async {
    if (!isFormFilled) return;

    setState(() => isLoading = true);

    final result = await AuthService.loginUser(
      emailController.text.trim(),
      passwordController.text.trim(),
    );

    setState(() => isLoading = false);

    if (result == 'success') {
      if (mounted) {
        setState(() {
          _hasSavedToken = true;
        });
      }

      final role = await AuthService.getRole();

      // Offer to enable biometrics if supported and not yet enabled
      if (_biometricAvailable && !_biometricEnabled) {
        final enable = await showDialog<bool>(
          context: context,
          builder:
              (_) => AlertDialog(
                title: const Text('Aktifkan Sidik Jari?'),
                content: const Text(
                  'Aktifkan login sidik jari untuk masuk lebih cepat di perangkat ini.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('NANTI'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('YA'),
                  ),
                ],
              ),
        );

        if (enable == true) {
          await AuthService.setBiometricEnabled(true);
          if (mounted) setState(() => _biometricEnabled = true);
        }
      }

      // Navigate based on role
      if (role == 'admin') {
        Navigator.pushReplacementNamed(context, '/admin-dashboard');
      } else {
        Navigator.pushReplacementNamed(context, '/home');
      }
    } else {
      showErrorDialog(
        result ?? 'Akun tidak ditemukan. Coba lagi dengan email yang benar.',
      );
    }
  }

  Future<void> _biometricSignIn() async {
    if (!_hasSavedToken) {
      showErrorDialog(
        'Session login tidak ditemukan. Silakan login pakai email dan password dulu, lalu aktifkan sidik jari lagi.',
      );
      return;
    }

    setState(() => isLoading = true);
    final res = await AuthService.authenticateWithBiometrics();
    setState(() => isLoading = false);

    if (res == 'success') {
      final role = await AuthService.getRole();
      if (role == 'admin') {
        if (mounted)
          Navigator.pushReplacementNamed(context, '/admin-dashboard');
      } else {
        if (mounted) Navigator.pushReplacementNamed(context, '/home');
      }
    } else if (res == 'no_token') {
      await AuthService.setBiometricEnabled(false);
      if (mounted) {
        setState(() {
          _biometricEnabled = false;
          _hasSavedToken = false;
        });
      }
      showErrorDialog(
        'Session login sudah habis/terhapus. Login manual dulu, lalu aktifkan sidik jari kembali.',
      );
    } else {
      showErrorDialog('Autentikasi sidik jari gagal. Kode: $res');
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                /// CUSTOMIZABLE: Login form background
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.textPrimary.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/xmotocar.png',
                    height: 84,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Masuk ke MaRent',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,

                      /// CUSTOMIZABLE: Login title text color
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: emailController,

                    /// CUSTOMIZABLE: Email input text color
                    style: TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      filled: true,

                      /// CUSTOMIZABLE: Email input background
                      fillColor: AppColors.textFieldBackground,
                      hintText: 'Email',
                      prefixIcon: Icon(
                        Icons.person,

                        /// CUSTOMIZABLE: Email icon color
                        color: AppColors.infoColor,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: passwordController,
                    obscureText: !isPasswordVisible,

                    /// CUSTOMIZABLE: Password input text color
                    style: TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      filled: true,

                      /// CUSTOMIZABLE: Password input background
                      fillColor: AppColors.textFieldBackground,
                      hintText: 'Password',
                      prefixIcon: Icon(
                        Icons.lock,

                        /// CUSTOMIZABLE: Password icon color
                        color: AppColors.infoColor,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          isPasswordVisible
                              ? Icons.visibility_off
                              : Icons.visibility,

                          /// CUSTOMIZABLE: Visibility toggle icon color
                          color: AppColors.infoColor,
                        ),
                        onPressed:
                            () => setState(
                              () => isPasswordVisible = !isPasswordVisible,
                            ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          (isFormFilled && !isLoading) ? handleLogin : null,
                      style: ElevatedButton.styleFrom(
                        /// CUSTOMIZABLE: Login button background (enabled)
                        backgroundColor:
                            isFormFilled
                                ? AppColors.infoColor
                                : AppColors.buttonDisabled,
                        foregroundColor:
                            isFormFilled
                                ? AppColors.buttonText
                                : AppColors.textSecondary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child:
                          isLoading
                              ? SpinKitFadingCircle(
                                color: AppColors.buttonText,
                                size: 28.0,
                              )
                              : Text(
                                'LOGIN',
                                style: TextStyle(
                                  color:
                                      isFormFilled
                                          ? AppColors.buttonText
                                          : AppColors.textSecondary,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.1,
                                ),
                              ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, '/register'),
                    child: Text.rich(
                      TextSpan(
                        text: 'Buat Akun? ',

                        /// CUSTOMIZABLE: Register link text color
                        style: TextStyle(color: AppColors.textSecondary),
                        children: [
                          TextSpan(
                            text: 'Klik Disini',
                            style: TextStyle(
                              /// CUSTOMIZABLE: Register link highlight color
                              color: AppColors.infoColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Biometric quick sign-in when enabled
                  if (_biometricAvailable && _hasSavedToken) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: isLoading ? null : _biometricSignIn,
                        icon: Icon(
                          Icons.fingerprint,

                          /// CUSTOMIZABLE: Biometric button icon color
                          color: AppColors.infoColor,
                        ),
                        label: Text(
                          'Masuk dengan Sidik Jari',

                          /// CUSTOMIZABLE: Biometric button text color
                          style: TextStyle(color: AppColors.infoColor),
                        ),
                      ),
                    ),
                  ],
                  if (_biometricAvailable && _biometricEnabled) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: isLoading ? null : _resetBiometricSetup,
                      child: const Text('Reset sidik jari'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
