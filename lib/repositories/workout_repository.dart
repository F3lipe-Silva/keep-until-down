import '../models/workout.dart';
import '../models/activity_modality.dart';
import '../models/training_plan.dart';
import '../services/cloud_sync_service.dart';
import '../services/local_storage_service.dart';

class WorkoutRepository {
  static final WorkoutRepository _instance = WorkoutRepository._internal();
  factory WorkoutRepository() => _instance;
  WorkoutRepository._internal();

  final List<Workout> _workouts = [];

  List<Workout> get workouts => List.unmodifiable(_workouts);

  Future<void> loadWorkouts() async {
    final local = LocalStorageService();
    await local.initialize();
    final value = local.read('workouts');
    _workouts.clear();
    if (value is List) {
      for (final item in value) {
        if (item is Map) {
          _workouts.add(Workout.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      _workouts.sort((a, b) => b.date.compareTo(a.date));
    } else {
      await _persist(markDirty: false);
    }
  }

  Future<void> addWorkout(Workout workout) async {
    _workouts.insert(0, workout);
    await _persist();
  }

  Workout? findPlanSessionCompletion({
    required String planTitle,
    required String title,
    required ActivityModality modality,
  }) {
    for (final workout in _workouts) {
      if (_matchesPlanSession(
        workout,
        planTitle: planTitle,
        title: title,
        modality: modality,
      )) {
        return workout;
      }
    }
    return null;
  }

  bool isPlanSessionCompleted({
    required String planTitle,
    required String title,
    required ActivityModality modality,
  }) =>
      findPlanSessionCompletion(
        planTitle: planTitle,
        title: title,
        modality: modality,
      ) !=
      null;

  bool _matchesPlanSession(
    Workout workout, {
    required String planTitle,
    required String title,
    required ActivityModality modality,
  }) {
    if (workout.title != title) return false;
    if (workout.planTitle != null) return workout.planTitle == planTitle;
    // O histórico antigo não identificava o plano; o plano de esteira usava
    // a modalidade corrida nas versões anteriores.
    return workout.modality == modality ||
        (modality == ActivityModality.treadmill &&
            workout.modality == ActivityModality.run);
  }

  /// Registra apenas a realização informada pelo usuário, sem inventar tempo,
  /// distância, GPS ou intervalos concluídos. Retorna false se já houver registro.
  Future<bool> completePlanSessionManually({
    required String title,
    required ActivityModality modality,
    String? planTitle,
  }) async {
    if (planTitle == null
        ? _workouts.any(
            (workout) => workout.title == title && workout.planTitle == null,
          )
        : isPlanSessionCompleted(
            planTitle: planTitle,
            title: title,
            modality: modality,
          )) {
      return false;
    }
    _workouts.insert(
      0,
      Workout(
        title: title,
        date: DateTime.now(),
        totalSeconds: 0,
        path: const [],
        modality: modality,
        planTitle: planTitle,
        completedManually: true,
      ),
    );
    await _persist();
    return true;
  }

  /// Apaga somente as sessões do plano, preservando atividades livres.
  Future<void> removeWorkoutsForPlan(TrainingPlan plan) async {
    final sessions = <(String, ActivityModality)>{
      for (final week in plan.weeks)
        for (final session in week.workouts)
          ('Semana ${week.weekNumber} - ${session.title}', session.modality),
    };
    _workouts.removeWhere((workout) {
      if (workout.planTitle != null) return workout.planTitle == plan.title;
      return sessions.any(
        (session) => _matchesPlanSession(
          workout,
          planTitle: plan.title,
          title: session.$1,
          modality: session.$2,
        ),
      );
    });
    await _persist();
  }

  Future<void> removeWorkoutsByTitlePrefix(String prefix) async {
    _workouts.removeWhere((w) => w.title.startsWith(prefix));
    await _persist();
  }

  Future<void> clearAllWorkouts() async {
    _workouts.clear();
    await _persist();
  }

  Future<void> _persist({bool markDirty = true}) async {
    await LocalStorageService().write(
      'workouts',
      _workouts.map((workout) => workout.toJson()).toList(),
      markDirty: markDirty,
    );
    if (markDirty) CloudSyncService().scheduleSync();
  }
}
