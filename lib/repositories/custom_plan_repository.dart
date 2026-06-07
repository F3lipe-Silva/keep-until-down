import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/training_plan.dart';
import '../models/workout_interval.dart';
import '../models/activity_modality.dart';

class CustomPlanRepository {
  static final CustomPlanRepository _instance = CustomPlanRepository._internal();
  factory CustomPlanRepository() => _instance;
  CustomPlanRepository._internal();

  final List<WorkoutSession> _customWorkouts = [];

  List<WorkoutSession> get customWorkouts => List.unmodifiable(_customWorkouts);

  Future<File> _getFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/custom_workouts.json');
  }

  Future<void> loadCustomWorkouts() async {
    final file = await _getFile();
    if (await file.exists()) {
      final content = await file.readAsString();
      final List<dynamic> jsonData = jsonDecode(content);
      _customWorkouts.clear();
      // Simplified loading: Assuming structure is simple for now
      _customWorkouts.addAll(jsonData.map((item) => WorkoutSession(
        title: item['title'],
        modality: ActivityModality.values.firstWhere(
          (e) => e.toString() == (item['modality'] ?? 'ActivityModality.run'),
          orElse: () => ActivityModality.run,
        ),
        intervals: (item['intervals'] as List).map((i) => WorkoutInterval(
          type: ActivityType.values.firstWhere((e) => e.toString() == i['type']),
          durationSeconds: i['durationSeconds'],
          distanceKm: i['distanceKm'],
        )).toList(),
      )).toList());
    }
  }

  Future<void> addCustomWorkout(WorkoutSession workout) async {
    _customWorkouts.add(workout);
    await _saveCustomWorkouts();
  }

  Future<void> removeCustomWorkout(int index) async {
    if (index >= 0 && index < _customWorkouts.length) {
      _customWorkouts.removeAt(index);
      await _saveCustomWorkouts();
    }
  }

  Future<void> updateCustomWorkout(int index, WorkoutSession workout) async {
    if (index >= 0 && index < _customWorkouts.length) {
      _customWorkouts[index] = workout;
      await _saveCustomWorkouts();
    }
  }

  Future<void> _saveCustomWorkouts() async {
    final file = await _getFile();
    final jsonData = jsonEncode(_customWorkouts.map((w) => {
      'title': w.title,
      'modality': w.modality.toString(),
      'intervals': w.intervals.map((i) => {
        'type': i.type.toString(),
        'durationSeconds': i.durationSeconds,
        'distanceKm': i.distanceKm,
      }).toList(),
    }).toList());
    await file.writeAsString(jsonData);
  }
}
