import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/workout_repository.dart';

class WeeklyMomentumChart extends StatelessWidget {
  const WeeklyMomentumChart({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayWeekday = now.weekday; // 1 = Monday, 7 = Sunday

    // Find the start of the current week (Monday at 00:00)
    final startOfWeek = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 7));

    // Initialize map of weekday -> distance
    final Map<int, double> dailyDistance = {
      1: 0.0, // Mon
      2: 0.0, // Tue
      3: 0.0, // Wed
      4: 0.0, // Thu
      5: 0.0, // Fri
      6: 0.0, // Sat
      7: 0.0, // Sun
    };

    // Populate daily distance
    for (var w in WorkoutRepository().workouts) {
      if (w.date.isAfter(startOfWeek) && w.date.isBefore(endOfWeek)) {
        final day = w.date.weekday;
        dailyDistance[day] = (dailyDistance[day] ?? 0.0) + (w.distance ?? 0.0);
      }
    }

    // Find max distance to normalize heights
    final maxDistance = dailyDistance.values.fold(
      0.0,
      (max, val) => val > max ? val : max,
    );

    // Get current week number of the year (approximate)
    final int weekNumber = _getWeekNumber(now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'RITMO SEMANAL',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'SEMANA $weekNumber',
              style: const TextStyle(
                color: AppColors.primaryContainer,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                fontFamily: 'JetBrains Mono',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 150,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildBar(
                'SEG',
                dailyDistance[1]!,
                maxDistance,
                todayWeekday == 1,
              ),
              _buildBar(
                'TER',
                dailyDistance[2]!,
                maxDistance,
                todayWeekday == 2,
              ),
              _buildBar(
                'QUA',
                dailyDistance[3]!,
                maxDistance,
                todayWeekday == 3,
              ),
              _buildBar(
                'QUI',
                dailyDistance[4]!,
                maxDistance,
                todayWeekday == 4,
              ),
              _buildBar(
                'SEX',
                dailyDistance[5]!,
                maxDistance,
                todayWeekday == 5,
              ),
              _buildBar(
                'SAB',
                dailyDistance[6]!,
                maxDistance,
                todayWeekday == 6,
              ),
              _buildBar(
                'DOM',
                dailyDistance[7]!,
                maxDistance,
                todayWeekday == 7,
              ),
            ],
          ),
        ),
      ],
    );
  }

  int _getWeekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final daysPast = date.difference(firstDayOfYear).inDays;
    return ((daysPast + firstDayOfYear.weekday) / 7).ceil();
  }

  Widget _buildBar(
    String day,
    double distance,
    double maxDistance,
    bool isToday,
  ) {
    // Height factor is proportional to distance, capped at 1.0 and min 0.0
    // If maxDistance is 0, height factor is 0.0
    double heightFactor = 0.0;
    if (maxDistance > 0) {
      heightFactor = (distance / maxDistance).clamp(0.0, 1.0);
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: Tooltip(
            message: '${distance.toStringAsFixed(1)} km',
            child: Container(
              width: 24,
              alignment: Alignment.bottomCenter,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(6),
                border: isToday
                    ? Border.all(
                        color: AppColors.primaryContainer.withValues(
                          alpha: 0.5,
                        ),
                        width: 1,
                      )
                    : null,
              ),
              child: FractionallySizedBox(
                heightFactor: heightFactor > 0 ? heightFactor : 0.05,
                child: Container(
                  width: 24,
                  decoration: BoxDecoration(
                    color: isToday
                        ? AppColors.primaryContainer
                        : AppColors.primaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: isToday
                        ? [
                            BoxShadow(
                              color: AppColors.primaryContainer.withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          day,
          style: TextStyle(
            color: isToday
                ? AppColors.primaryContainer
                : AppColors.onSurfaceVariant,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
