import '../models/training_plan.dart';
import '../models/workout_interval.dart';
import '../models/activity_modality.dart';
import '../services/cloud_sync_service.dart';
import '../services/local_storage_service.dart';

class CustomPlanRepository {
  static final CustomPlanRepository _instance =
      CustomPlanRepository._internal();
  factory CustomPlanRepository() => _instance;
  CustomPlanRepository._internal();

  final List<WorkoutSession> _customWorkouts = [];

  List<WorkoutSession> get customWorkouts => List.unmodifiable(_customWorkouts);

  Future<void> loadCustomWorkouts() async {
    final local = LocalStorageService();
    await local.initialize();
    final value = local.read('customWorkouts');
    _customWorkouts.clear();
    if (value is List) {
      for (final item in value) {
        if (item is Map) {
          _customWorkouts.add(
            _sessionFromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    } else {
      await _persist(markDirty: false);
    }
  }

  Future<void> addCustomWorkout(WorkoutSession workout) async {
    _customWorkouts.add(workout);
    await _persist();
  }

  Future<void> removeCustomWorkout(int index) async {
    if (index < 0 || index >= _customWorkouts.length) return;
    _customWorkouts.removeAt(index);
    await _persist();
  }

  Future<void> updateCustomWorkout(int index, WorkoutSession workout) async {
    if (index < 0 || index >= _customWorkouts.length) return;
    _customWorkouts[index] = workout;
    await _persist();
  }

  Map<String, dynamic> _sessionToJson(WorkoutSession w) => {
    'title': w.title,
    'modality': w.modality.name,
    'intervals': w.intervals
        .map(
          (i) => {
            'type': i.type.name,
            'durationSeconds': i.durationSeconds,
            'distanceKm': i.distanceKm,
            'repetitions': i.repetitions,
            'targetSpeedKph': i.targetSpeedKph,
            'targetInclinePercent': i.targetInclinePercent,
            'cue': i.cue,
          },
        )
        .toList(),
  };

  WorkoutSession _sessionFromJson(Map<String, dynamic> d) {
    final intervals = (d['intervals'] as List)
        .map(
          (i) => WorkoutInterval(
            type: ActivityType.values.firstWhere(
              (e) => e.name == (i['type'] as String),
              orElse: () => ActivityType.run,
            ),
            durationSeconds: i['durationSeconds'] as int?,
            distanceKm: i['distanceKm'] != null
                ? (i['distanceKm'] as num).toDouble()
                : null,
            repetitions: i['repetitions'] as int?,
            targetSpeedKph: i['targetSpeedKph'] != null
                ? (i['targetSpeedKph'] as num).toDouble()
                : null,
            targetInclinePercent: i['targetInclinePercent'] != null
                ? (i['targetInclinePercent'] as num).toDouble()
                : null,
            cue: i['cue'] as String?,
          ),
        )
        .toList();
    return WorkoutSession(
      title: d['title'],
      modality: ActivityModality.values.firstWhere(
        (e) => e.name == (d['modality'] ?? 'run'),
        orElse: () => ActivityModality.run,
      ),
      intervals: intervals,
    );
  }

  Future<void> _persist({bool markDirty = true}) async {
    await LocalStorageService().write(
      'customWorkouts',
      _customWorkouts.map(_sessionToJson).toList(),
      markDirty: markDirty,
    );
    if (markDirty) CloudSyncService().scheduleSync();
  }
}
