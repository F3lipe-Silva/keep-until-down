import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/workout_repository.dart';
import '../../../models/activity_modality.dart';

class StatsBento extends StatelessWidget {
  const StatsBento({super.key});

  @override
  Widget build(BuildContext context) {
    final workouts = WorkoutRepository().workouts;

    final cardioWorkouts = workouts.where((w) =>
        w.modality == ActivityModality.run ||
        w.modality == ActivityModality.walk ||
        w.modality == ActivityModality.stationaryBike ||
        w.modality == ActivityModality.jumpRope).toList();

    final forceWorkouts = workouts.where((w) =>
        w.modality == ActivityModality.plank ||
        w.modality == ActivityModality.pushUp).toList();

    final cardioMinutes = (cardioWorkouts.fold(0, (sum, w) => sum + w.totalSeconds) / 60).toStringAsFixed(0);
    final forceMinutes = (forceWorkouts.fold(0, (sum, w) => sum + w.totalSeconds) / 60).toStringAsFixed(0);

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _StatItem(label: 'TREINOS CARDIO', value: '${cardioWorkouts.length}'),
        _StatItem(label: 'MINUTOS CARDIO', value: '$cardioMinutes MIN'),
        _StatItem(label: 'TREINOS FORÇA', value: '${forceWorkouts.length}'),
        _StatItem(label: 'MINUTOS FORÇA', value: '$forceMinutes MIN'),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.surfaceContainer, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'JetBrains Mono')),
        ],
      ),
    );
  }
}
