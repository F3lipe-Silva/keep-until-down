enum ActivityType { run, walk }

class WorkoutInterval {
  final ActivityType type;
  final int? durationSeconds;
  final double? distanceKm;

  WorkoutInterval({required this.type, this.durationSeconds, this.distanceKm})
      : assert(durationSeconds != null || distanceKm != null, 'Either duration or distance must be provided');
}
