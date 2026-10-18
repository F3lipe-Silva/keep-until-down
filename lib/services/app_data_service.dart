import 'package:flutter/foundation.dart';

import '../repositories/custom_plan_repository.dart';
import '../repositories/nutrition_repository.dart';
import '../repositories/goal_repository.dart';
import '../repositories/gym_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/shoe_repository.dart';
import '../repositories/weekly_routine_repository.dart';
import '../repositories/workout_repository.dart';

class AppDataService {
  const AppDataService._();

  /// Lets previously opened tabs refresh after account switches or cloud sync.
  static final ValueNotifier<int> dataRevision = ValueNotifier<int>(0);

  static Future<void> reloadAll() async {
    await Future.wait([
      ProfileRepository().load(),
      WorkoutRepository().loadWorkouts(),
      WeeklyRoutineRepository().load(),
      GoalRepository().loadGoal(),
      ShoeRepository().loadShoes(),
      GymRepository().loadAll(),
      CustomPlanRepository().loadCustomWorkouts(),
      NutritionRepository().load(),
    ]);
    dataRevision.value++;
  }
}
