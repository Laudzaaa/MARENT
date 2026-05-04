import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../services/coin_service.dart';
import '../services/voucher_service.dart';

class MiniGamePage extends StatefulWidget {
  const MiniGamePage({super.key});

  @override
  State<MiniGamePage> createState() => _MiniGamePageState();
}

class _MiniGamePageState extends State<MiniGamePage> {
  final Random _random = Random();
  Timer? _timer;
  StreamSubscription? _gyroSubscription;

  static const double _playerWidth = 54;
  static const double _playerHeight = 92;
  static const double _obstacleWidth = 52;
  static const double _obstacleHeight = 86;
  static const double _laneWidth = 78;
  static const double _roadHeight = 560;
  static const double _gyroThreshold = 0.5;
  static const int _gyroCooldown = 200;

  int _playerLane = 1;
  int _obstacleLane = 1;
  double _obstacleY = -120;
  int _score = 0;
  int _coins = 0;
  bool _isLoadingCoins = true;
  bool _isRunning = false;
  bool _isGameOver = false;
  bool _isRewardDialogOpen = false;
  DateTime _lastGyroMove = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadCoins();
    _initializeGyro();
  }

  void _initializeGyro() {
    _gyroSubscription = gyroscopeEventStream().listen((GyroscopeEvent event) {
      if (!_isRunning) return;

      final now = DateTime.now();
      if (now.difference(_lastGyroMove).inMilliseconds < _gyroCooldown) {
        return;
      }

      // Use Y axis (roll): tilting right (positive) or left (negative)
      if (event.y > _gyroThreshold) {
        _moveRight();
        _lastGyroMove = now;
      } else if (event.y < -_gyroThreshold) {
        _moveLeft();
        _lastGyroMove = now;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _gyroSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadCoins() async {
    final coins = await CoinService.getCoins();
    if (!mounted) {
      return;
    }
    setState(() {
      _coins = coins;
      _isLoadingCoins = false;
    });
  }

  Future<void> _startGame() async {
    if (_isRunning) {
      return;
    }

    final canPlay = await CoinService.consumeCoin();
    if (!canPlay) {
      if (!mounted) {
        return;
      }
      showDialog<void>(
        context: context,
        builder:
            (context) => AlertDialog(
              title: const Text('Koin Tidak Cukup'),
              content: const Text(
                'Kamu butuh 1 koin untuk bermain. Lakukan rental kendaraan untuk mendapatkan koin.',
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
      );
      return;
    }

    final latestCoins = await CoinService.getCoins();
    if (!mounted) {
      return;
    }

    _timer?.cancel();
    setState(() {
      _coins = latestCoins;
      _playerLane = 1;
      _obstacleLane = _random.nextInt(3);
      _obstacleY = -120;
      _score = 0;
      _isRunning = true;
      _isGameOver = false;
    });

    _timer = Timer.periodic(const Duration(milliseconds: 60), (_) {
      if (!_isRunning) {
        return;
      }

      setState(() {
        // Increase speed for every 1 score point to make the game progressively harder.
        final speed = min(10 + _score * 1.0, 30.0);
        _obstacleY += speed;
        if (_obstacleY > _roadHeight) {
          _score += 1;
          _obstacleY = -120;
          _obstacleLane = _random.nextInt(3);
        }
      });

      if (_checkCollision()) {
        _endGame();
      }
    });
  }

  bool _checkCollision() {
    if (_obstacleLane != _playerLane) {
      return false;
    }

    final playerTop = _roadHeight - 24 - _playerHeight;
    final playerBottom = playerTop + _playerHeight;
    final obstacleTop = _obstacleY;
    final obstacleBottom = _obstacleY + _obstacleHeight;

    return obstacleBottom >= playerTop && obstacleTop <= playerBottom;
  }

  void _moveLeft() {
    if (_playerLane > 0 && _isRunning) {
      setState(() => _playerLane -= 1);
    }
  }

  void _moveRight() {
    if (_playerLane < 2 && _isRunning) {
      setState(() => _playerLane += 1);
    }
  }

  void _endGame() {
    if (_isRewardDialogOpen) {
      return;
    }
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isGameOver = true;
    });
    _showRewardDialog();
  }

  Future<void> _showRewardDialog() async {
    _isRewardDialogOpen = true;
    final discount = _random.nextInt(14) + 2;
    final voucherCode = 'MARENT-$discount-${1000 + _random.nextInt(9000)}';
    try {
      await VoucherService.saveVoucher(
        code: voucherCode,
        discountPercent: discount,
      );

      if (!mounted) {
        return;
      }

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            title: const Text('Game Selesai'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Skor kamu: $_score'),
                const SizedBox(height: 8),
                const Text('Selamat! Kamu dapat voucher acak:'),
                const SizedBox(height: 6),
                Text(
                  '$discount% OFF',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F6FEB),
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  voucherCode,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Voucher juga langsung tersimpan dan bisa dipilih di halaman pembayaran.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF5A6570)),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _startGame();
                },
                child: const Text('Main Lagi'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      );
    } catch (e, stackTrace) {
      print('Error saving voucher: $e');
      print('Stack trace: $stackTrace');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kendala: ${e.toString()}\nCoba lagi atau hubungi support.',
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      _isRewardDialogOpen = false;
    }
  }

  double _laneToX(int lane) {
    return (lane - 1) * _laneWidth;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mini Game MaRent Racer')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFEFF5FF),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Skor: $_score',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B2733),
                  ),
                ),
                Text(
                  _isRunning
                      ? 'Koin: $_coins | Status: Berjalan'
                      : 'Koin: $_coins | Status: Siap',
                  style: const TextStyle(color: Color(0xFF44515E)),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: Container(
                width: 250,
                height: _roadHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2026),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _RoadPainter()),
                    ),
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 90),
                      bottom: 24,
                      left: 125 + _laneToX(_playerLane) - (_playerWidth / 2),
                      child: _CarSprite(
                        width: _playerWidth,
                        height: _playerHeight,
                        color: const Color(0xFF00BCD4),
                      ),
                    ),
                    Positioned(
                      top: _obstacleY,
                      left:
                          125 + _laneToX(_obstacleLane) - (_obstacleWidth / 2),
                      child: _CarSprite(
                        width: _obstacleWidth,
                        height: _obstacleHeight,
                        color: const Color(0xFFFF7043),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isLoadingCoins)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: CircularProgressIndicator(),
            )
          else if (!_isRunning)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _startGame,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(
                    _isGameOver ? 'Main Lagi (1 Koin)' : 'Mulai Game (1 Koin)',
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _moveLeft,
                    icon: const Icon(Icons.arrow_left),
                    label: const Text('Kiri'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _moveRight,
                    icon: const Icon(Icons.arrow_right),
                    label: const Text('Kanan'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CarSprite extends StatelessWidget {
  const _CarSprite({
    required this.width,
    required this.height,
    required this.color,
  });

  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: width * 0.65,
            height: height * 0.2,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [_Wheel(), _Wheel()],
            ),
          ),
        ],
      ),
    );
  }
}

class _Wheel extends StatelessWidget {
  const _Wheel();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 14,
      decoration: BoxDecoration(
        color: const Color(0xFF101318),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = const Color(0x55FFFFFF)
          ..strokeWidth = 2;

    final laneDashHeight = 18.0;
    final laneGap = 14.0;
    for (var y = 0.0; y < size.height; y += laneDashHeight + laneGap) {
      canvas.drawLine(
        Offset(size.width / 3, y),
        Offset(size.width / 3, y + laneDashHeight),
        paint,
      );
      canvas.drawLine(
        Offset((size.width / 3) * 2, y),
        Offset((size.width / 3) * 2, y + laneDashHeight),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
