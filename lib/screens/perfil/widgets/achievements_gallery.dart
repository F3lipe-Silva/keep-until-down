import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

class AchievementsGallery extends StatelessWidget {
  const AchievementsGallery({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Conquistas', style: TextStyle(color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.bold)),
            TextButton(onPressed: () {}, child: const Text('VER TODAS', style: TextStyle(color: AppColors.primaryContainer))),
          ],
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          childAspectRatio: 0.8,
          children: [
            _AchievementItem(label: 'PRIMEIROS 3KM', icon: Icons.workspace_premium),
            _AchievementItem(label: 'VELOCISTA', icon: Icons.bolt),
            _AchievementItem(label: '5KM CONCLUÍDO', icon: Icons.timer),
          ],
        ),
      ],
    );
  }
}

class _AchievementItem extends StatelessWidget {
  final String label;
  final IconData icon;
  const _AchievementItem({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.surfaceContainer),
          child: Icon(icon, color: AppColors.primaryContainer, size: 32),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: AppColors.onSurface, fontSize: 10, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
      ],
    );
  }
}
