import '../models/gym_workout.dart';

/// Represents a completed workout session for tracking progress.
class TrainingSession {
  final String sheetId;
  final String sheetName;
  final DateTime completedAt;
  final int durationSeconds;
  final List<SessionExerciseData> exercises;

  TrainingSession({
    required this.sheetId,
    required this.sheetName,
    required this.completedAt,
    required this.durationSeconds,
    required this.exercises,
  });

  Map<String, dynamic> toJson() => {
    'sheetId': sheetId,
    'sheetName': sheetName,
    'completedAt': completedAt.toIso8601String(),
    'durationSeconds': durationSeconds,
    'exercises': exercises.map((e) => e.toJson()).toList(),
  };

  factory TrainingSession.fromJson(Map<String, dynamic> json) =>
      TrainingSession(
        sheetId: (json['sheetId'] as String?) ?? '',
        sheetName: (json['sheetName'] as String?) ?? '',
        completedAt: json['completedAt'] != null
            ? DateTime.tryParse(json['completedAt'].toString()) ??
                DateTime.now()
            : DateTime.now(),
        durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
        exercises: json['exercises'] is List
            ? (json['exercises'] as List)
                .whereType<Map>()
                .map((e) =>
                    SessionExerciseData.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : [],
      );
}

/// Data captured for a single exercise during a completed session.
class SessionExerciseData {
  final String exerciseId;
  final String exerciseName;
  final String muscleGroup;
  final String equipment;
  final List<GymSet> sets;

  SessionExerciseData({
    required this.exerciseId,
    required this.exerciseName,
    required this.muscleGroup,
    required this.equipment,
    required this.sets,
  });

  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'exerciseName': exerciseName,
    'muscleGroup': muscleGroup,
    'equipment': equipment,
    'sets': sets.map((s) => s.toJson()).toList(),
  };

  factory SessionExerciseData.fromJson(Map<String, dynamic> json) =>
      SessionExerciseData(
        exerciseId: (json['exerciseId'] as String?) ?? '',
        exerciseName: (json['exerciseName'] as String?) ?? '',
        muscleGroup: (json['muscleGroup'] as String?) ?? '',
        equipment: (json['equipment'] as String?) ?? '',
        sets: json['sets'] is List
            ? (json['sets'] as List)
                .whereType<Map>()
                .map((s) => GymSet.fromJson(Map<String, dynamic>.from(s)))
                .toList()
            : [],
      );
}
