import 'package:flutter/material.dart';

import '../../../models/gym_workout.dart';
import '../../../theme/app_theme.dart';

class ExerciseMedia extends StatelessWidget {
  final GymExercise exercise;
  final double height;
  final double? width;
  final BorderRadius borderRadius;
  final bool animate;
  final bool showBadge;
  final BoxFit fit;

  const ExerciseMedia({
    super.key,
    required this.exercise,
    this.height = 210,
    this.width,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.animate = true,
    this.showBadge = true,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    // shortcut: exercise images are not bundled yet; add local assets when available.
    return ClipRRect(
      borderRadius: borderRadius,
      child: Container(
        width: width,
        height: height,
        color: AppColors.surfaceContainerHigh,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.fitness_center,
                  color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                  size: height < 100 ? 24 : 40,
                ),
                if (height >= 110) ...[
                  const SizedBox(height: 8),
                  Text(
                    exercise.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.75),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
