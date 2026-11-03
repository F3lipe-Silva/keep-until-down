// ignore_for_file: deprecated_member_use
import 'package:flutter/foundation.dart';

import '../services/local_storage_service.dart';

class GoalRepository extends ChangeNotifier {
  static final GoalRepository _instance = GoalRepository._internal();
  factory GoalRepository() => _instance;
  GoalRepository._internal();

  double _weeklyGoalKm = 20.0;
  bool _isDistanceGoalEnabled = false;
  String? _selectedPlanTitle;
  int _weeklyTrainingDays = 4;

  double get weeklyGoalKm => _weeklyGoalKm;
  bool get isDistanceGoalEnabled => _isDistanceGoalEnabled;
  String? get selectedPlanTitle => _selectedPlanTitle;

  /// Quantos dias por semana o usuário pretende treinar.
  int get weeklyTrainingDays => _weeklyTrainingDays;

  /// Descansos permitidos por semana (7 - meta de treinos).
  int get allowedRestDays => 7 - _weeklyTrainingDays;

  Future<void> loadGoal() async {
    final local = LocalStorageService();
    await local.initialize();
    final value = local.read('goal');
    if (value is Map) {
      final data = Map<String, dynamic>.from(value);
      _weeklyGoalKm = (data['weeklyGoalKm'] as num?)?.toDouble() ?? 20.0;
      _isDistanceGoalEnabled = data['isDistanceGoalEnabled'] as bool? ?? false;
      _selectedPlanTitle = data['selectedPlanTitle'] as String?;
      _weeklyTrainingDays = ((data['weeklyTrainingDays'] as num?)?.toInt() ?? 4)
          .clamp(1, 7);
    } else {
      await _persist(markDirty: false);
    }
    notifyListeners();
  }

  Future<void> setWeeklyGoal(double km) async {
    _weeklyGoalKm = km;
    await _persist();
    notifyListeners();
  }

  Future<void> setDistanceGoalEnabled(bool enabled) async {
    _isDistanceGoalEnabled = enabled;
    await _persist();
    notifyListeners();
  }

  Future<void> setSelectedPlan(String? title) async {
    _selectedPlanTitle = title;
    await _persist();
    notifyListeners();
  }

  Future<void> setWeeklyTrainingDays(int days) async {
    _weeklyTrainingDays = days.clamp(1, 7);
    await _persist();
    notifyListeners();
  }

  Future<void> _persist({bool markDirty = true}) async {
    await LocalStorageService().write('goal', {
      'weeklyGoalKm': _weeklyGoalKm,
      'isDistanceGoalEnabled': _isDistanceGoalEnabled,
      'selectedPlanTitle': _selectedPlanTitle,
      'weeklyTrainingDays': _weeklyTrainingDays,
    }, markDirty: markDirty);
  }
}
