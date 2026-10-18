// ignore_for_file: deprecated_member_use
import '../models/weekly_routine.dart';
import '../services/cloud_sync_service.dart';
import '../services/local_storage_service.dart';

class WeeklyRoutineRepository {
  static final WeeklyRoutineRepository _instance =
      WeeklyRoutineRepository._internal();
  factory WeeklyRoutineRepository() => _instance;
  WeeklyRoutineRepository._internal();

  final List<WeeklyRoutineDay> _routineDays = [];

  List<WeeklyRoutineDay> get routineDays => List.unmodifiable(_routineDays);

  Future<void> load() async {
    final local = LocalStorageService();
    await local.initialize();
    _routineDays.clear();
    final value = local.read('weeklyRoutine');
    if (value is List) {
      for (final item in value) {
        if (item is Map) {
          _routineDays.add(
            WeeklyRoutineDay.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final addedDefaults = _ensureDefaultRoutine();
    _routineDays.sort((a, b) => a.dayIndex.compareTo(b.dayIndex));
    if (value is! List || addedDefaults.isNotEmpty) {
      await _persist(markDirty: false);
    }
  }

  List<WeeklyRoutineDay> _ensureDefaultRoutine() {
    final defaultTitles = [
      'Descanso', // Domingo
      'Foco da Semana', // Segunda
      'Treino Cardio', // Terça
      'Treino Academia', // Quarta
      'Cardio Leve', // Quinta
      'Treino Força', // Sexta
      'Descanso Ativo', // Sábado
    ];
    final existing = _routineDays.map((d) => d.dayIndex).toSet();
    final added = <WeeklyRoutineDay>[];
    for (int i = 0; i < 7; i++) {
      if (existing.contains(i)) continue;
      final day = WeeklyRoutineDay(
        dayIndex: i,
        title: defaultTitles[i],
        type: i == 0 || i == 6 ? 'rest' : 'custom',
        notes: i == 0 || i == 6
            ? 'Dia de recuperar as energias.'
            : 'Defina seu foco para o dia.',
      );
      _routineDays.add(day);
      added.add(day);
    }
    return added;
  }

  Future<void> updateDay(WeeklyRoutineDay updatedDay) async {
    final index = _routineDays.indexWhere(
      (day) => day.dayIndex == updatedDay.dayIndex,
    );
    if (index != -1) {
      _routineDays[index] = updatedDay;
    } else {
      _routineDays.add(updatedDay);
      _routineDays.sort((a, b) => a.dayIndex.compareTo(b.dayIndex));
    }
    await _persist();
  }

  WeeklyRoutineDay getDay(int dayIndex) {
    if (_routineDays.isEmpty) {
      _ensureDefaultRoutine();
    }
    return _routineDays.firstWhere(
      (day) => day.dayIndex == dayIndex,
      orElse: () =>
          WeeklyRoutineDay(dayIndex: dayIndex, title: 'Descanso', type: 'rest'),
    );
  }

  WeeklyRoutineDay getTodayRoutine() {
    final now = DateTime.now();
    final dayOfWeek =
        now.weekday % 7; // Sunday = 0, Monday = 1, ..., Saturday = 6
    return getDay(dayOfWeek);
  }

  Future<void> _persist({bool markDirty = true}) async {
    await LocalStorageService().write(
      'weeklyRoutine',
      _routineDays.map((day) => day.toJson()).toList(),
      markDirty: markDirty,
    );
    if (markDirty) CloudSyncService().scheduleSync();
  }
}
