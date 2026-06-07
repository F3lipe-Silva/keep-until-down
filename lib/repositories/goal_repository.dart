import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class GoalRepository {
  static final GoalRepository _instance = GoalRepository._internal();
  factory GoalRepository() => _instance;
  GoalRepository._internal();

  double _weeklyGoalKm = 20.0;
  String? _selectedPlanTitle;

  double get weeklyGoalKm => _weeklyGoalKm;
  String? get selectedPlanTitle => _selectedPlanTitle;

  Future<File> _getFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/goals.json');
  }

  Future<void> loadGoal() async {
    final file = await _getFile();
    if (await file.exists()) {
      try {
        final content = await file.readAsString();
        final Map<String, dynamic> jsonData = jsonDecode(content);
        _weeklyGoalKm = (jsonData['weeklyGoalKm'] as num).toDouble();
        _selectedPlanTitle = jsonData['selectedPlanTitle'] as String?;
      } catch (_) {
        _weeklyGoalKm = 20.0;
      }
    }
  }

  Future<void> setWeeklyGoal(double km) async {
    _weeklyGoalKm = km;
    await _saveGoal();
  }

  Future<void> setSelectedPlan(String? title) async {
    _selectedPlanTitle = title;
    await _saveGoal();
  }

  Future<void> _saveGoal() async {
    final data = <String, dynamic>{
      'weeklyGoalKm': _weeklyGoalKm,
    };
    if (_selectedPlanTitle != null) {
      data['selectedPlanTitle'] = _selectedPlanTitle;
    }
    final file = await _getFile();
    final jsonData = jsonEncode(data);
    await file.writeAsString(jsonData);
  }
}
