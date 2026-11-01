import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/workout_repository.dart';

class ProgressionMap extends StatelessWidget {
  const ProgressionMap({super.key});

  @override
  Widget build(BuildContext context) {
    final workouts = WorkoutRepository().workouts;

    // Find the maximum distance achieved in a single workout
    final maxDistance = workouts.fold(
      0.0,
      (maxVal, w) =>
          (w.distance ?? 0.0) > maxVal ? (w.distance ?? 0.0) : maxVal,
    );

    // Milestones definitions
    final List<Map<String, dynamic>> milestones = [
      {'label': '3K', 'value': 3.0},
      {'label': '5K', 'value': 5.0},
      {'label': '8K', 'value': 8.0},
      {'label': '10K', 'value': 10.0},
    ];

    // Determine state for each node
    // isCompleted: if maxDistance >= milestoneValue
    // isCurrent: if it is the first milestone that is NOT completed
    int? currentIdx;
    for (int i = 0; i < milestones.length; i++) {
      final val = milestones[i]['value'] as double;
      if (maxDistance < val) {
        currentIdx = i;
        break;
      }
    }

    // Progress bar width factor (how much of the bar is green)
    double progressWidthFactor = 0.0;
    if (maxDistance >= 10.0) {
      progressWidthFactor = 1.0;
    } else if (maxDistance <= 0.0) {
      progressWidthFactor = 0.0;
    } else {
      // Linear mapping between milestones for progress bar visualization
      if (maxDistance < 3.0) {
        progressWidthFactor =
            (maxDistance / 3.0) * 0.125; // maps 0..3 to 0..12.5%
      } else if (maxDistance < 5.0) {
        progressWidthFactor =
            0.25 + ((maxDistance - 3.0) / 2.0) * 0.25; // maps 3..5 to 25..50%
      } else if (maxDistance < 8.0) {
        progressWidthFactor =
            0.50 + ((maxDistance - 5.0) / 3.0) * 0.25; // maps 5..8 to 50..75%
      } else {
        progressWidthFactor =
            0.75 + ((maxDistance - 8.0) / 2.0) * 0.25; // maps 8..10 to 75..100%
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'MARCAS DE DISTÂNCIA',
          style: TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 100,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.2),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background line
              Container(
                height: 4,
                width: double.infinity,
                color: AppColors.surfaceContainerHigh,
              ),

              // Progress indicator line
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: progressWidthFactor.clamp(0.0, 1.0),
                  child: Container(
                    height: 4,
                    color: AppColors.primaryContainer,
                  ),
                ),
              ),

              // Nodes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(milestones.length, (index) {
                  final label = milestones[index]['label'] as String;
                  final value = milestones[index]['value'] as double;
                  final isCompleted = maxDistance >= value;
                  final isCurrent = index == currentIdx;

                  return _buildNode(label, isCompleted, isCurrent: isCurrent);
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNode(String label, bool isCompleted, {bool isCurrent = false}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted
                ? AppColors.primaryContainer
                : (isCurrent
                      ? AppColors.background
                      : AppColors.surfaceContainerHigh),
            border: Border.all(
              color: isCurrent || isCompleted
                  ? AppColors.primaryContainer
                  : AppColors.outlineVariant.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: isCurrent
              ? Center(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryContainer,
                    ),
                  ),
                )
              : (isCompleted
                    ? const Icon(
                        Icons.check,
                        size: 14,
                        color: AppColors.onPrimaryFixed,
                      )
                    : null),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: isCompleted || isCurrent
                ? AppColors.primary
                : AppColors.onSurfaceVariant,
            fontSize: 10,
            fontWeight: isCompleted || isCurrent
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
