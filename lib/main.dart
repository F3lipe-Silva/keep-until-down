import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'navigation/main_navigation.dart';
import 'repositories/workout_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/weekly_routine_repository.dart';
import 'repositories/goal_repository.dart';
import 'repositories/shoe_repository.dart';
import 'repositories/gym_repository.dart';
import 'repositories/custom_plan_repository.dart';
import 'services/workout_background_service.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.initialize();
  await WorkoutBackgroundService.initialize();
  await Future.wait([
    ProfileRepository().load(),
    WorkoutRepository().loadWorkouts(),
    WeeklyRoutineRepository().load(),
    GoalRepository().loadGoal(),
    ShoeRepository().loadShoes(),
    GymRepository().loadAll(),
    CustomPlanRepository().loadCustomWorkouts(),
  ]);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Keep Until Down',
      theme: AppTheme.darkTheme,
      home: const MainNavigation(),
    );
  }
}
