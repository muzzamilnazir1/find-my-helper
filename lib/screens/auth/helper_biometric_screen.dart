import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class HelperBiometricScreen extends StatefulWidget {
  const HelperBiometricScreen({super.key});

  @override
  State<HelperBiometricScreen> createState() => _HelperBiometricScreenState();
}

class _HelperBiometricScreenState extends State<HelperBiometricScreen>
    with SingleTickerProviderStateMixin {
  static const Color kGreen = AppColors.primary;

  late final AnimationController _pulse;
  bool _scanning = false;
  bool _done = false;
  double _progress = 0.0;   // 0.0 → 1.0
  Timer? _progressTimer;
  bool _fingerDown = false; // finger dabaya hua hai?

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    _progressTimer?.cancel();
    super.dispose();
  }

  // Finger dabaya → progress badhna shuru
  void _onFingerDown() {
    if (_done) return;
    setState(() {
      _fingerDown = true;
      _scanning = true;
    });
    _progressTimer?.cancel();
    // Har 60ms mein progress badhao (~2.5 sec mein complete)
    _progressTimer = Timer.periodic(
      const Duration(milliseconds: 60),
      (t) {
        if (!_fingerDown) {
          t.cancel();
          return;
        }
        setState(() {
          _progress += 0.024;
          if (_progress >= 1.0) {
            _progress = 1.0;
            _done = true;
            _scanning = false;
            _fingerDown = false;
            t.cancel();
            _pulse.stop();
            // Thodi der baad wapas
            Future.delayed(const Duration(milliseconds: 900), () {
              if (mounted) Navigator.pop(context, true);
            });
          }
        });
      },
    );
  }

  // Finger uthaya → progress ruk jaye (reset nahi, wahin ruke)
  void _onFingerUp() {
    if (_done) return;
    setState(() {
      _fingerDown = false;
      _scanning = false;
    });
    _progressTimer?.cancel();
  }

  int get _percent => (_progress * 100).round();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: const Text('Biometric Verification',
            style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Fingerprint with circular progress — press & hold
              GestureDetector(
                onTapDown: (_) => _onFingerDown(),
                onTapUp: (_) => _onFingerUp(),
                onTapCancel: _onFingerUp,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, __) {
                    final scale =
                        _scanning ? 1.0 + _pulse.value * 0.05 : 1.0;
                    return Transform.scale(
                      scale: scale,
                      child: SizedBox(
                        height: 190, width: 190,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Circular progress ring
                            SizedBox(
                              height: 190, width: 190,
                              child: CircularProgressIndicator(
                                value: _progress,
                                strokeWidth: 8,
                                backgroundColor:
                                    kGreen.withValues(alpha: 0.12),
                                valueColor:
                                    const AlwaysStoppedAnimation(kGreen),
                              ),
                            ),
                            // Inner circle + fingerprint
                            Container(
                              height: 150, width: 150,
                              decoration: BoxDecoration(
                                color: _done
                                    ? kGreen
                                    : kGreen.withValues(
                                        alpha: _scanning ? 0.18 : 0.10),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _done
                                    ? Icons.check_rounded
                                    : Icons.fingerprint,
                                size: 80,
                                color: _done ? Colors.white : kGreen,
                              ),
                            ),
                            // Percentage text (jab scan ho raha)
                            if (_scanning && !_done)
                              Positioned(
                                bottom: 30,
                                child: Text(
                                  '$_percent%',
                                  style: const TextStyle(
                                    color: kGreen,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 36),

              Text(
                _done
                    ? 'Verified Successfully!'
                    : _scanning
                        ? 'Scanning... $_percent%'
                        : 'Verify Your Identity',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _done
                    ? 'Your biometric verification is complete.'
                    : _fingerDown
                        ? 'Keep your finger placed until complete...'
                        : 'Press and hold the fingerprint\nto verify your identity.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),

              // Hint chip (jab tak start nahi kiya)
              if (!_done && !_scanning)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(
                    color: kGreen.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.touch_app_rounded,
                          color: kGreen, size: 20),
                      SizedBox(width: 8),
                      Text('Tap & hold the fingerprint above',
                          style: TextStyle(
                            color: kGreen,
                            fontWeight: FontWeight.w800,
                          )),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
