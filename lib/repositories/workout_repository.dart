import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/workout.dart';

class WorkoutRepository {
  static final WorkoutRepository _instance = WorkoutRepository._internal();
  factory WorkoutRepository() => _instance;
  WorkoutRepository._internal();

  final List<Workout> _workouts = [];

  List<Workout> get workouts => List.unmodifiable(_workouts);

  Future<File> _getFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/workouts.json');
  }

  Future<void> loadWorkouts() async {
    final file = await _getFile();
    if (await file.exists()) {
      final content = await file.readAsString();
      final List<dynamic> jsonData = jsonDecode(content);
      _workouts.clear();
      _workouts.addAll(jsonData.map((item) => Workout.fromJson(item)).toList());
    }
  }

  Future<void> addWorkout(Workout workout) async {
    _workouts.insert(0, workout);
    await _saveWorkouts();
  }

  Future<void> removeWorkoutsByTitlePrefix(String prefix) async {
    _workouts.removeWhere((w) => w.title.startsWith(prefix));
    await _saveWorkouts();
  }

  Future<void> clearAllWorkouts() async {
    _workouts.clear();
    await _saveWorkouts();
  }

  Future<void> _saveWorkouts() async {
    final file = await _getFile();
    final jsonData = jsonEncode(_workouts.map((w) => w.toJson()).toList());
    await file.writeAsString(jsonData);
  }
}
