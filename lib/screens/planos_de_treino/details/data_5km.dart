import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';

final TrainingPlan plan5km = TrainingPlan(
  title: '5km Training Plan',
  description: '8-week program to reach 5km.',
  weeks: [
    _createWeek(1, 'Base', 6, 60, 120),
    _createWeek(2, 'Base', 5, 90, 120),
    _createWeek(3, 'Base', 4, 120, 120),
    _createWeek(4, 'Base', 3, 180, 120),
    _createWeek(5, 'Volume', 3, 300, 120), // Placeholder logic
    _createWeek(6, 'Volume', 2, 480, 120), // Placeholder logic
    _createWeek(7, 'Resistance', 1, 900, 120), // Placeholder logic
    _createWeek(8, 'Target', 1, 1800, 0), // Placeholder logic
  ],
);

Week _createWeek(int weekNum, String focus, int repetitions, int runTime, int walkTime) {
  final intervals = [
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 300), // Warm-up
    ...List.generate(repetitions, (i) => [
      WorkoutInterval(type: ActivityType.run, durationSeconds: runTime),
      if (walkTime > 0) WorkoutInterval(type: ActivityType.walk, durationSeconds: walkTime),
    ]).expand((i) => i),
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 300), // Cool-down
  ];

  return Week(
    weekNumber: weekNum,
    focus: focus,
    workouts: [
      WorkoutSession(title: 'Dia 1 - 5km', intervals: intervals),
      WorkoutSession(title: 'Dia 2 - 5km', intervals: intervals),
      WorkoutSession(title: 'Dia 3 - 5km', intervals: intervals),
    ],
  );
}
