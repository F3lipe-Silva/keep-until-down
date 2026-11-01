import 'activity_modality.dart';
import 'workout_interval.dart';

enum StretchingOption { both, onlyInitial, onlyFinal, none }

extension StretchingOptionX on StretchingOption {
  bool get includesInitial =>
      this == StretchingOption.both || this == StretchingOption.onlyInitial;

  bool get includesFinal =>
      this == StretchingOption.both || this == StretchingOption.onlyFinal;
}

/// Default stretching duration for a modality. It is only a starting point:
/// every screen that uses it lets the user type a different amount of minutes.
int defaultStretchSecondsFor(ActivityModality modality) {
  if (modality == ActivityModality.plank) return 60;
  if (modality == ActivityModality.jumpRope ||
      modality == ActivityModality.pushUp) {
    return 120;
  }
  return 300;
}

bool hasInitialStretching(List<WorkoutInterval> intervals) {
  if (intervals.isEmpty) return false;
  final first = intervals.first;
  return first.type == ActivityType.walk &&
      (first.durationSeconds == 300 ||
          first.durationSeconds == 60 ||
          first.durationSeconds == 120);
}

bool hasFinalStretching(List<WorkoutInterval> intervals) {
  if (intervals.length < 2) return false;
  final last = intervals.last;
  return last.type == ActivityType.walk &&
      (last.durationSeconds == 300 ||
          last.durationSeconds == 60 ||
          last.durationSeconds == 120);
}

/// Rebuilds the stretching segments with the selected option and the minutes
/// chosen by the user. Any stretching already present in the plan is replaced
/// so the typed duration is always respected.
List<WorkoutInterval> applyStretchingOption(
  List<WorkoutInterval> intervals,
  StretchingOption option,
  ActivityModality modality, {
  int? initialStretchSeconds,
  int? finalStretchSeconds,
}) {
  final list = List<WorkoutInterval>.from(intervals);
  final fallback = defaultStretchSecondsFor(modality);
  final initialSeconds = initialStretchSeconds ?? fallback;
  final finalSeconds = finalStretchSeconds ?? fallback;

  if (hasInitialStretching(list)) {
    list.removeAt(0);
  }
  if (hasFinalStretching(list)) {
    list.removeLast();
  }

  if (option.includesInitial) {
    list.insert(
      0,
      WorkoutInterval(type: ActivityType.walk, durationSeconds: initialSeconds),
    );
  }
  if (option.includesFinal) {
    list.add(
      WorkoutInterval(type: ActivityType.walk, durationSeconds: finalSeconds),
    );
  }

  return list;
}
