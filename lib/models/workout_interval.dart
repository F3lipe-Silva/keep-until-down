enum ActivityType { run, walk }

class WorkoutInterval {
  final ActivityType type;
  final int? durationSeconds;
  final double? distanceKm;
  final int? repetitions;

  WorkoutInterval({required this.type, this.durationSeconds, this.distanceKm, this.repetitions})
      : assert(durationSeconds != null || distanceKm != null || repetitions != null,
            'Either duration, distance, or repetitions must be provided');
}
