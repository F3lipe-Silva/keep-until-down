import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

class ProgressionLevel extends StatelessWidget {
  const ProgressionLevel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('PROGRESSÃO PARA PRO', style: TextStyle(color: AppColors.onSurface, fontSize: 12, fontWeight: FontWeight.bold)),
              Text('8.420 / 10.000 XP', style: TextStyle(color: AppColors.primaryContainer, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: 0.84,
              minHeight: 6,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: const AlwaysStoppedAnimation(AppColors.primaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
