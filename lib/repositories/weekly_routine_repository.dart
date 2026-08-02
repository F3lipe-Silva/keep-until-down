// ignore_for_file: deprecated_member_use
import '../models/weekly_routine.dart';
import '../services/appwrite_service.dart';

class WeeklyRoutineRepository {
  static final WeeklyRoutineRepository _instance = WeeklyRoutineRepository._internal();
  factory WeeklyRoutineRepository() => _instance;
  WeeklyRoutineRepository._internal();

  final List<WeeklyRoutineDay> _routineDays = [];

  static const String _collection = 'weekly_routine';

  List<WeeklyRoutineDay> get routineDays => List.unmodifiable(_routineDays);

  static String _docIdForDay(int dayIndex) => 'day_$dayIndex';

  Future<void> load() async {
    _routineDays.clear();
    try {
      final res = await AppwriteService.database.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
      );
      _routineDays.addAll(res.documents.map((doc) {
        final d = doc.data;
        return WeeklyRoutineDay.fromJson({...d, 'dayIndex': d['dayIndex']});
      }));
    } catch (_) {
      // Offline: fall through to default setup.
    }

    if (_routineDays.length < 7) {
      _setupDefaultRoutine();
    }
    _routineDays.sort((a, b) => a.dayIndex.compareTo(b.dayIndex));
  }

  void _setupDefaultRoutine() {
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
    for (int i = 0; i < 7; i++) {
      if (existing.contains(i)) continue;
      final day = WeeklyRoutineDay(
        dayIndex: i,
        title: defaultTitles[i],
        type: i == 0 || i == 6 ? 'rest' : 'custom',
        notes: i == 0 || i == 6 ? 'Dia de recuperar as energias.' : 'Defina seu foco para o dia.',
      );
      _routineDays.add(day);
      _upsertDoc(day);
    }
  }

  Future<void> updateDay(WeeklyRoutineDay updatedDay) async {
    final index = _routineDays.indexWhere((day) => day.dayIndex == updatedDay.dayIndex);
    if (index != -1) {
      _routineDays[index] = updatedDay;
    } else {
      _routineDays.add(updatedDay);
      _routineDays.sort((a, b) => a.dayIndex.compareTo(b.dayIndex));
    }
    await _upsertDoc(updatedDay);
  }

  WeeklyRoutineDay getDay(int dayIndex) {
    if (_routineDays.isEmpty) {
      _setupDefaultRoutine();
    }
    return _routineDays.firstWhere(
      (day) => day.dayIndex == dayIndex,
      orElse: () => WeeklyRoutineDay(
        dayIndex: dayIndex,
        title: 'Descanso',
        type: 'rest',
      ),
    );
  }

  WeeklyRoutineDay getTodayRoutine() {
    final now = DateTime.now();
    final dayOfWeek = now.weekday % 7; // Sunday = 0, Monday = 1, ..., Saturday = 6
    return getDay(dayOfWeek);
  }

  Future<void> _upsertDoc(WeeklyRoutineDay day) async {
    try {
      await AppwriteService.database.upsertDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: _docIdForDay(day.dayIndex),
        data: day.toJson(),
      );
    } catch (_) {
      // Offline: value stays in memory for the session.
    }
  }
}
