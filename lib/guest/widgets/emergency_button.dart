import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

class EmergencyButton extends StatefulWidget {
  const EmergencyButton({super.key, required this.onConfirmed});

  final VoidCallback onConfirmed;

  @override
  State<EmergencyButton> createState() => _EmergencyButtonState();
}

class _EmergencyButtonState extends State<EmergencyButton> {
  Timer? _timer;
  double _progress = 0;
  bool _isHolding = false;

  void _startHold() {
    const tick = Duration(milliseconds: 50);
    const holdDuration = Duration(seconds: 3);
    _timer?.cancel();
    setState(() {
      _progress = 0;
      _isHolding = true;
    });

    _timer = Timer.periodic(tick, (timer) {
      setState(() {
        _progress += tick.inMilliseconds / holdDuration.inMilliseconds;
      });

      if (_progress >= 1) {
        timer.cancel();
        setState(() {
          _progress = 0;
          _isHolding = false;
        });
        widget.onConfirmed();
      }
    });
  }

  void _cancelHold() {
    _timer?.cancel();
    setState(() {
      _progress = 0;
      _isHolding = false;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progressValue = _progress <= 0 ? 0.0 : _progress.clamp(0.0, 1.0);

    return GestureDetector(
      onTapDown: (_) => _startHold(),
      onTapUp: (_) => _cancelHold(),
      onTapCancel: _cancelHold,
      child: Column(
        children: [
          SizedBox(
            height: 128,
            width: 128,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 128,
                  width: 128,
                  child: CircularProgressIndicator(
                    value: progressValue,
                    strokeWidth: 5,
                    backgroundColor: Colors.white10,
                    color: AppColors.emergencyRed,
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  height: _isHolding ? 100 : 102,
                  width: _isHolding ? 100 : 102,
                  decoration: BoxDecoration(
                    color: _isHolding
                        ? const Color(0xFFE52D23)
                        : AppColors.emergencyRed,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.emergencyRed.withValues(alpha: 0.35),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      _isHolding ? 'Keep Holding' : 'Hold for SOS',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        letterSpacing: 0.2,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _isHolding ? 'Release to cancel' : 'Press and hold for 3 seconds',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
