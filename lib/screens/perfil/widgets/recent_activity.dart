import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/workout_repository.dart';
import '../../../models/workout.dart';
import '../../planos_de_treino/details/workout_detail_screen.dart';
import '../workout_history_screen.dart';

class RecentActivity extends StatelessWidget {
  const RecentActivity({super.key});

  @override
  Widget build(BuildContext context) {
    final workouts = WorkoutRepository().workouts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Atividade Recente', style: TextStyle(color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.bold)),
            if (workouts.isNotEmpty)
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const WorkoutHistoryScreen()),
                  );
                },
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('VER TODAS', style: TextStyle(color: AppColors.primaryContainer, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (workouts.isEmpty)
          const Text('Nenhuma atividade ainda.', style: TextStyle(color: AppColors.onSurfaceVariant)),
        ...workouts.take(5).map((workout) => _ActivityItem(workout: workout)),
      ],
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final Workout workout;
  const _ActivityItem({required this.workout});

  @override
  Widget build(BuildContext context) {
    final dateStr = '${workout.date.day.toString().padLeft(2, '0')}/${workout.date.month.toString().padLeft(2, '0')}';
    final totalMinutes = (workout.totalSeconds / 60).toStringAsFixed(0);
    
    // Improved title display
    String displayTitle = workout.title;
    
    // Always include distance if available in status text
    String distanceText = (workout.distance != null && workout.distance! > 0) 
        ? ' • ${workout.distance!.toStringAsFixed(2)} km' 
        : '';
    
    String statusText;
    if (workout.totalIntervals != null && workout.totalIntervals! > 1) {
      statusText = 'Total: $totalMinutes min • ${workout.intervalsCompleted}/${workout.totalIntervals} int$distanceText';
    } else {
      statusText = 'Total: $totalMinutes min$distanceText';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => WorkoutDetailScreen(workout: workout),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.directions_run, color: AppColors.primaryContainer),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(displayTitle, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                            Text(dateStr, style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 10)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Text(statusText, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
