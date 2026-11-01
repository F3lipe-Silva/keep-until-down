import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

class ProgressionBar extends StatelessWidget {
  final double currentDistance;
  final double goalDistance;

  const ProgressionBar({
    super.key,
    required this.currentDistance,
    required this.goalDistance,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (currentDistance / goalDistance).clamp(0.0, 1.0);
    final percentage = (progress * 100).toInt();

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'TRAINING GOAL: 10K PRO',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '$percentage%',
              style: const TextStyle(
                color: AppColors.primaryContainer,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 12,
            backgroundColor: AppColors.surfaceContainerHighest,
            valueColor: const AlwaysStoppedAnimation(
              AppColors.primaryContainer,
            ),
          ),
        ),
      ],
    );
  }
}
