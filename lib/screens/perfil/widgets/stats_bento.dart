import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/workout_repository.dart';

class StatsBento extends StatelessWidget {
  const StatsBento({super.key});

  @override
  Widget build(BuildContext context) {
    final workouts = WorkoutRepository().workouts;
    final totalRuns = workouts.length;
    
    String longestRun = '0:00';
    
    if (totalRuns > 0) {
      final bestRun = workouts.reduce((curr, next) => curr.totalSeconds > next.totalSeconds ? curr : next);
      longestRun = bestRun.formattedDuration;
    }

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _StatItem(label: 'TOTAL TIME', value: '${(workouts.fold(0, (sum, w) => sum + w.totalSeconds) / 60).toStringAsFixed(0)} MIN'),
        _StatItem(label: 'LONGEST RUN', value: longestRun),
        _StatItem(label: 'RUNS', value: '$totalRuns'),
        _StatItem(label: 'LAST RUN', value: totalRuns > 0 ? workouts.first.formattedDuration : '0:00'),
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
