import 'workout_interval.dart';
import 'activity_modality.dart';

class WorkoutSession {
  final String title;
  final List<WorkoutInterval> intervals;
  final ActivityModality modality;

  WorkoutSession({
    required this.title,
    required this.intervals,
    this.modality = ActivityModality.run,
  });
}

class Week {
  final int weekNumber;
  final String focus;
  final List<WorkoutSession> workouts;

  Week({required this.weekNumber, required this.focus, required this.workouts});
}

class TrainingPlan {
  final String title;
  final String description;
  final List<Week> weeks;

  TrainingPlan({
    required this.title,
    required this.description,
    required this.weeks,
  });
}
