import 'activity_modality.dart';

class Workout {
  final String title;
  final DateTime date;
  final int totalSeconds;
  final int? intervalsCompleted;
  final int? totalIntervals;
  final double? distance;
  final List<Map<String, double>> path;
  final List<double> splits;
  final ActivityModality modality;

  /// Plano que originou a sessão. Nulo nos registros antigos e atividades livres.
  final String? planTitle;

  /// Marcado fora do acompanhamento do aplicativo, sem métricas presumidas.
  final bool completedManually;
  final List<String>? gymExerciseNames;
  final List<Map<String, dynamic>>? gymExerciseDetails;

  Workout({
    required this.title,
    required this.date,
    required this.totalSeconds,
    this.intervalsCompleted,
    this.totalIntervals,
    this.distance,
    required this.path,
    this.splits = const [],
    this.modality = ActivityModality.run,
    this.planTitle,
    this.completedManually = false,
    this.gymExerciseNames,
    this.gymExerciseDetails,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'date': date.toIso8601String(),
    'totalSeconds': totalSeconds,
    'intervalsCompleted': intervalsCompleted,
    'totalIntervals': totalIntervals,
    'distance': distance,
    'path': path,
    'splits': splits,
    'modality': modality.name,
    if (planTitle != null) 'planTitle': planTitle,
    'completedManually': completedManually,
    if (gymExerciseNames != null) 'gymExerciseNames': gymExerciseNames,
    if (gymExerciseDetails != null) 'gymExerciseDetails': gymExerciseDetails,
  };

  factory Workout.fromJson(Map<String, dynamic> json) => Workout(
    title: json['title'],
    date: DateTime.parse(json['date']),
    totalSeconds: json['totalSeconds'],
    intervalsCompleted: json['intervalsCompleted'],
    totalIntervals: json['totalIntervals'],
    distance: json['distance']?.toDouble(),
    path: (json['path'] as List)
        .map((e) => Map<String, double>.from(e))
        .toList(),
    splits: json['splits'] != null
        ? (json['splits'] as List).map((e) => (e as num).toDouble()).toList()
        : const [],
    modality: json['modality'] != null
        ? ActivityModality.values.firstWhere(
            (e) => e.name == json['modality'],
            orElse: () => ActivityModality.run,
          )
        : ActivityModality.run,
    planTitle: json['planTitle'] as String?,
    completedManually: json['completedManually'] == true,
    gymExerciseNames: json['gymExerciseNames'] != null
        ? (json['gymExerciseNames'] as List).cast<String>()
        : null,
    gymExerciseDetails: json['gymExerciseDetails'] != null
        ? (json['gymExerciseDetails'] as List).cast<Map<String, dynamic>>()
        : null,
  );

  String get formattedDuration {
    final minutes = totalSeconds ~/ 60;
    final remainingSeconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }
}
