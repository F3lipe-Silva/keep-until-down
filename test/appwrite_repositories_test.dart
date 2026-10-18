import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/repositories/profile_repository.dart';
import 'package:keepuntildown/repositories/workout_repository.dart';
import 'package:keepuntildown/repositories/weekly_routine_repository.dart';
import 'package:keepuntildown/repositories/goal_repository.dart';
import 'package:keepuntildown/repositories/shoe_repository.dart';
import 'package:keepuntildown/repositories/gym_repository.dart';
import 'package:keepuntildown/repositories/custom_plan_repository.dart';
import 'package:keepuntildown/models/workout.dart';
import 'package:keepuntildown/models/activity_modality.dart';
import 'package:keepuntildown/models/shoe.dart';
import 'package:keepuntildown/models/training_plan.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<String?> getApplicationDocumentsPath() async =>
      Directory.systemTemp.path;

  @override
  Future<String?> getApplicationSupportPath() async =>
      Directory.systemTemp.path;

  @override
  Future<String?> getTemporaryPath() async => Directory.systemTemp.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  PathProviderPlatform.instance = _FakePathProvider();
  const runIntegrationTests = bool.fromEnvironment('RUN_APPWRITE_TESTS');
  const integrationSkip =
      'Requer Appwrite real. Execute com --dart-define=RUN_APPWRITE_TESTS=true.';

  test('ProfileRepository initializes and loads from Appwrite', () async {
    final repo = ProfileRepository();
    await repo.load();
    expect(repo.name, isNotEmpty);
  }, skip: runIntegrationTests ? false : integrationSkip);

  test('GoalRepository initializes and loads from Appwrite', () async {
    final repo = GoalRepository();
    await repo.loadGoal();
    expect(repo.weeklyGoalKm, greaterThan(0));
  }, skip: runIntegrationTests ? false : integrationSkip);

  test('WeeklyRoutineRepository initializes and loads from Appwrite', () async {
    final repo = WeeklyRoutineRepository();
    await repo.load();
    expect(repo.routineDays.length, 7);
  }, skip: runIntegrationTests ? false : integrationSkip);

  test('WorkoutRepository and ShoeRepository load from Appwrite', () async {
    final workoutRepo = WorkoutRepository();
    await workoutRepo.loadWorkouts();
    expect(workoutRepo.workouts, isA<List<Workout>>());

    final shoeRepo = ShoeRepository();
    await shoeRepo.loadShoes();
    expect(shoeRepo.shoes, isA<List<Shoe>>());
  }, skip: runIntegrationTests ? false : integrationSkip);

  test(
    'WorkoutRepository creates, lists and cleans up a workout on Appwrite',
    () async {
      final workoutRepo = WorkoutRepository();
      final testWorkout = Workout(
        title: 'TEST_INTEGRATION_RUN',
        date: DateTime.now(),
        totalSeconds: 1200,
        intervalsCompleted: 1,
        totalIntervals: 1,
        distance: 3.5,
        path: const [],
        splits: const [4.5, 4.8, 5.0],
        modality: ActivityModality.run,
      );

      await workoutRepo.addWorkout(testWorkout);
      await workoutRepo.loadWorkouts();
      expect(
        workoutRepo.workouts.any((w) => w.title == 'TEST_INTEGRATION_RUN'),
        isTrue,
      );

      // Clean up
      await workoutRepo.removeWorkoutsByTitlePrefix('TEST_INTEGRATION_');
      await workoutRepo.loadWorkouts();
      expect(
        workoutRepo.workouts.any((w) => w.title == 'TEST_INTEGRATION_RUN'),
        isFalse,
      );
    },
    skip: runIntegrationTests ? false : integrationSkip,
  );

  test(
    'GymRepository loads sheets, custom exercises and history from Appwrite',
    () async {
      final gymRepo = GymRepository();
      await gymRepo.loadAll();
      expect(gymRepo.getAllExercises(), isNotEmpty);
    },
    skip: runIntegrationTests ? false : integrationSkip,
  );

  test('CustomPlanRepository loads custom workouts from Appwrite', () async {
    final planRepo = CustomPlanRepository();
    await planRepo.loadCustomWorkouts();
    expect(planRepo.customWorkouts, isA<List<WorkoutSession>>());
  }, skip: runIntegrationTests ? false : integrationSkip);
}
