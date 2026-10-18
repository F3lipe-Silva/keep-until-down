enum ActivityType { run, walk }

class WorkoutInterval {
  final ActivityType type;
  final int? durationSeconds;
  final double? distanceKm;
  final int? repetitions;
  final double? targetSpeedKph;
  final double? targetInclinePercent;
  final String? cue;

  WorkoutInterval({
    required this.type,
    this.durationSeconds,
    this.distanceKm,
    this.repetitions,
    this.targetSpeedKph,
    this.targetInclinePercent,
    this.cue,
  }) : assert(
         durationSeconds != null || distanceKm != null || repetitions != null,
         'Either duration, distance, or repetitions must be provided',
       );

  bool get hasTreadmillTarget => targetSpeedKph != null;

  double get targetPaceMinPerKm {
    final speed = targetSpeedKph;
    if (speed == null || speed <= 0) return 0;
    return 60 / speed;
  }

  double get estimatedDistanceKm {
    final speed = targetSpeedKph;
    final seconds = durationSeconds;
    if (speed == null || seconds == null || speed <= 0 || seconds <= 0) {
      return 0;
    }
    return speed * seconds / 3600;
  }

  int get plannedDurationSeconds {
    final seconds = durationSeconds;
    if (seconds != null) return seconds;
    final speed = targetSpeedKph;
    final distance = distanceKm;
    if (speed == null || distance == null || speed <= 0 || distance <= 0) {
      return 0;
    }
    return (distance / speed * 3600).round();
  }
}
