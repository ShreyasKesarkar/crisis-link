import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

class ThreatBadge extends StatelessWidget {
  const ThreatBadge({super.key, required this.label, required this.score});

  final String label;
  final int score;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _colorForScore(score).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _colorForScore(score)),
      ),
      child: Text(
        '$label • $score/10',
        style: TextStyle(color: _colorForScore(score), fontWeight: FontWeight.w700),
      ),
    );
  }

  Color _colorForScore(int score) {
    if (score >= 9) return AppColors.critical;
    if (score >= 7) return AppColors.high;
    if (score >= 5) return AppColors.medium;
    if (score >= 3) return AppColors.low;
    return AppColors.minimal;
  }
}
