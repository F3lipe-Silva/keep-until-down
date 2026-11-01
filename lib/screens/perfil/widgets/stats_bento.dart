import 'package:flutter/material.dart';
import '../../../models/activity_modality.dart';
import '../../../repositories/workout_repository.dart';
import '../../../theme/app_theme.dart';

class StatsBento extends StatelessWidget {
  const StatsBento({super.key});

  @override
  Widget build(BuildContext context) {
    final workouts = WorkoutRepository().workouts;

    final cardioWorkouts = workouts
        .where(
          (w) =>
              w.modality == ActivityModality.run ||
              w.modality == ActivityModality.walk ||
              w.modality == ActivityModality.treadmill ||
              w.modality == ActivityModality.stationaryBike ||
              w.modality == ActivityModality.jumpRope,
        )
        .toList();

    final forceWorkouts = workouts
        .where(
          (w) =>
              w.modality == ActivityModality.plank ||
              w.modality == ActivityModality.pushUp ||
              w.modality == ActivityModality.gym,
        )
        .toList();

    final cardioMinutes =
        (cardioWorkouts.fold<int>(0, (sum, w) => sum + w.totalSeconds) / 60)
            .toStringAsFixed(0);
    final forceMinutes =
        (forceWorkouts.fold<int>(0, (sum, w) => sum + w.totalSeconds) / 60)
            .toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(
              Icons.insights_rounded,
              color: AppColors.primaryContainer,
              size: 18,
            ),
            SizedBox(width: 8),
            Text(
              'SEU RESUMO',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.38,
          children: [
            _StatItem(
              icon: Icons.directions_run,
              label: 'TREINOS CARDIO',
              value: '${cardioWorkouts.length}',
            ),
            _StatItem(
              icon: Icons.timer_outlined,
              label: 'MINUTOS CARDIO',
              value: '$cardioMinutes min',
              highlight: true,
            ),
            _StatItem(
              icon: Icons.fitness_center,
              label: 'TREINOS FORÇA',
              value: '${forceWorkouts.length}',
            ),
            _StatItem(
              icon: Icons.local_fire_department_outlined,
              label: 'MINUTOS FORÇA',
              value: '$forceMinutes min',
              highlight: true,
            ),
          ],
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primaryContainer, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            style: TextStyle(
              color: highlight ? AppColors.primaryContainer : AppColors.primary,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              fontFamily: 'JetBrains Mono',
            ),
          ),
        ],
      ),
    );
  }
}
