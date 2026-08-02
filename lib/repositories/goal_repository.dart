// ignore_for_file: deprecated_member_use
import '../services/appwrite_service.dart';

class GoalRepository {
  static final GoalRepository _instance = GoalRepository._internal();
  factory GoalRepository() => _instance;
  GoalRepository._internal();

  double _weeklyGoalKm = 20.0;
  String? _selectedPlanTitle;

  static const String _collection = 'goals';
  static const String _docId = 'default';

  double get weeklyGoalKm => _weeklyGoalKm;
  String? get selectedPlanTitle => _selectedPlanTitle;

  Future<void> loadGoal() async {
    try {
      final doc = await AppwriteService.database.getDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: _docId,
      );
      _weeklyGoalKm = (doc.data['weeklyGoalKm'] as num?)?.toDouble() ?? 20.0;
      _selectedPlanTitle = doc.data['selectedPlanTitle'];
    } catch (_) {
      _weeklyGoalKm = 20.0;
    }
  }

  Future<void> setWeeklyGoal(double km) async {
    _weeklyGoalKm = km;
    await _persist();
  }

  Future<void> setSelectedPlan(String? title) async {
    _selectedPlanTitle = title;
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await AppwriteService.database.upsertDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: _docId,
        data: {
          'weeklyGoalKm': _weeklyGoalKm,
          'selectedPlanTitle': _selectedPlanTitle,
        },
      );
    } catch (_) {
      // Offline: value stays in memory for the session.
    }
  }
}
