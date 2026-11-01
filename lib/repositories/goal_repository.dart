// ignore_for_file: deprecated_member_use
import '../services/local_storage_service.dart';

class GoalRepository {
  static final GoalRepository _instance = GoalRepository._internal();
  factory GoalRepository() => _instance;
  GoalRepository._internal();

  double _weeklyGoalKm = 20.0;
  bool _isDistanceGoalEnabled = false;
  String? _selectedPlanTitle;

  double get weeklyGoalKm => _weeklyGoalKm;
  bool get isDistanceGoalEnabled => _isDistanceGoalEnabled;
  String? get selectedPlanTitle => _selectedPlanTitle;

  Future<void> loadGoal() async {
    final local = LocalStorageService();
    await local.initialize();
    final value = local.read('goal');
    if (value is Map) {
      final data = Map<String, dynamic>.from(value);
      _weeklyGoalKm = (data['weeklyGoalKm'] as num?)?.toDouble() ?? 20.0;
      _isDistanceGoalEnabled = data['isDistanceGoalEnabled'] as bool? ?? false;
      _selectedPlanTitle = data['selectedPlanTitle'] as String?;
    } else {
      await _persist(markDirty: false);
    }
  }

  Future<void> setWeeklyGoal(double km) async {
    _weeklyGoalKm = km;
    await _persist();
  }

  Future<void> setDistanceGoalEnabled(bool enabled) async {
    _isDistanceGoalEnabled = enabled;
    await _persist();
  }

  Future<void> setSelectedPlan(String? title) async {
    _selectedPlanTitle = title;
    await _persist();
  }

  Future<void> _persist({bool markDirty = true}) async {
    await LocalStorageService().write('goal', {
      'weeklyGoalKm': _weeklyGoalKm,
      'isDistanceGoalEnabled': _isDistanceGoalEnabled,
      'selectedPlanTitle': _selectedPlanTitle,
    }, markDirty: markDirty);
  }
}
