import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/weekly_routine.dart';

class WeeklyRoutineRepository {
  static final WeeklyRoutineRepository _instance = WeeklyRoutineRepository._internal();
  factory WeeklyRoutineRepository() => _instance;
  WeeklyRoutineRepository._internal();

  final List<WeeklyRoutineDay> _routineDays = [];

  List<WeeklyRoutineDay> get routineDays => List.unmodifiable(_routineDays);

  Future<File> _getFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/weekly_routine.json');
  }

  Future<void> load() async {
    final file = await _getFile();
    _routineDays.clear();
    
    if (await file.exists()) {
      try {
        final content = await file.readAsString();
        final List<dynamic> jsonData = jsonDecode(content);
        _routineDays.addAll(jsonData.map((item) => WeeklyRoutineDay.fromJson(item)).toList());
      } catch (_) {
        _setupDefaultRoutine();
      }
    } else {
      _setupDefaultRoutine();
    }

    // Ensure we have exactly 7 days, sorted from 0 (Sunday) to 6 (Saturday)
    if (_routineDays.length < 7) {
      _setupDefaultRoutine();
    }
    _routineDays.sort((a, b) => a.dayIndex.compareTo(b.dayIndex));
  }

  void _setupDefaultRoutine() {
    _routineDays.clear();
    final defaultTitles = [
      'Descanso', // Domingo
      'Foco da Semana', // Segunda
      'Treino Cardio', // Terça
      'Treino Academia', // Quarta
      'Cardio Leve', // Quinta
      'Treino Força', // Sexta
      'Descanso Ativo', // Sábado
    ];
    for (int i = 0; i < 7; i++) {
      _routineDays.add(WeeklyRoutineDay(
        dayIndex: i,
        title: defaultTitles[i],
        type: i == 0 || i == 6 ? 'rest' : 'custom',
        notes: i == 0 || i == 6 ? 'Dia de recuperar as energias.' : 'Defina seu foco para o dia.',
      ));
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
    await _save();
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

  Future<void> _save() async {
    final file = await _getFile();
    final jsonData = jsonEncode(_routineDays.map((d) => d.toJson()).toList());
    await file.writeAsString(jsonData);
  }
}
