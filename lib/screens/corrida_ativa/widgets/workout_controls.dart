import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../theme/app_theme.dart';

class WorkoutControls extends StatelessWidget {
  final bool isPaused;
  final VoidCallback onTogglePause;
  final VoidCallback onFinish;
  final VoidCallback onSkipPrevious;
  final VoidCallback onSkipNext;

  const WorkoutControls({
    super.key,
    required this.isPaused,
    required this.onTogglePause,
    required this.onFinish,
    required this.onSkipPrevious,
    required this.onSkipNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: onSkipPrevious,
                icon: const Icon(Icons.skip_previous),
                color: AppColors.primary,
              ),
              const SizedBox(width: 20),
              IconButton(
                onPressed: onTogglePause,
                icon: Icon(isPaused ? Icons.play_arrow : Icons.pause),
                color: AppColors.primary,
                iconSize: 40,
              ),
              const SizedBox(width: 20),
              IconButton(
                onPressed: onSkipNext,
                icon: const Icon(Icons.skip_next),
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: () {
              HapticFeedback.heavyImpact();
              onFinish();
            },
            icon: const Icon(Icons.check_circle),
            label: const Text('FINISH'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
        ],
      ),
    );
  }
}
