import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';

class SessionCheckerPage extends StatefulWidget {
  const SessionCheckerPage({super.key});

  @override
  State<SessionCheckerPage> createState() => _SessionCheckerPageState();
}

class _SessionCheckerPageState extends State<SessionCheckerPage> {
  String _statusText = 'Memeriksa session...';

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    if (mounted) {
      setState(() {
        _statusText = 'Mengecek session login...';
      });
    }

    final isLoggedIn = await AuthService.isLoggedIn();

    if (!mounted) return;

    if (!isLoggedIn) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    if (mounted) {
      setState(() {
        _statusText = 'Verifikasi sidik jari...';
      });
    }

    final biometricSupported = await AuthService.hasBiometricSupport();
    if (!mounted) return;

    if (!biometricSupported) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    final authResult = await AuthService.authenticateWithBiometrics();
    if (!mounted) return;

    if (authResult != 'success') {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    final role = await AuthService.getRole();
    if (!mounted) return;

    if (role == 'admin') {
      Navigator.pushReplacementNamed(context, '/admin-dashboard');
    } else {
      // Start notifikasi jika user (bukan admin)
      NotificationService.startPeriodicCheck();
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.fingerprint, size: 56, color: Color(0xFF1F6FEB)),
            const SizedBox(height: 16),
            Text(
              _statusText,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF16212C),
              ),
            ),
            const SizedBox(height: 16),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
