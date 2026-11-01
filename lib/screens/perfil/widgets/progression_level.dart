import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/profile_repository.dart';

class ProgressionLevel extends StatelessWidget {
  const ProgressionLevel({super.key});

  String _formatXP(int value) {
    if (value >= 1000) {
      final double thousands = value / 1000.0;
      return thousands.toStringAsFixed(3).replaceAll('.', ',');
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final levelInfo = ProfileRepository().levelInfo;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PROGRESSÃO PARA NÍVEL ${levelInfo.level + 1}',
                style: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${_formatXP(levelInfo.currentLevelXP)} / ${_formatXP(levelInfo.nextLevelXP)} XP',
                style: const TextStyle(
                  color: AppColors.primaryContainer,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: levelInfo.progress,
              minHeight: 6,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: const AlwaysStoppedAnimation(
                AppColors.primaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
