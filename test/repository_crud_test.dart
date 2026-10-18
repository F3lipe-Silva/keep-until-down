import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/activity_modality.dart';
import 'package:keepuntildown/models/gym_workout.dart';
import 'package:keepuntildown/models/shoe.dart';
import 'package:keepuntildown/models/training_plan.dart';
import 'package:keepuntildown/models/weekly_routine.dart';
import 'package:keepuntildown/models/workout.dart';
import 'package:keepuntildown/models/workout_interval.dart';
import 'package:keepuntildown/repositories/custom_plan_repository.dart';
import 'package:keepuntildown/repositories/goal_repository.dart';
import 'package:keepuntildown/repositories/gym_repository.dart';
import 'package:keepuntildown/repositories/profile_repository.dart';
import 'package:keepuntildown/repositories/shoe_repository.dart';
import 'package:keepuntildown/repositories/weekly_routine_repository.dart';
import 'package:keepuntildown/repositories/workout_repository.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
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
  PathProviderPlatform.instance = _FakePathProvider();

  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('kud-crud-');
    await LocalStorageService().initialize(directory: directory);
  });

  setUp(() async {
    await LocalStorageService().switchToGuest();
    await LocalStorageService().replaceActiveData({});
    await Future.wait([
      ProfileRepository().load(),
      WorkoutRepository().loadWorkouts(),
      WeeklyRoutineRepository().load(),
      GoalRepository().loadGoal(),
      ShoeRepository().loadShoes(),
      GymRepository().loadAll(),
      CustomPlanRepository().loadCustomWorkouts(),
    ]);
  });

  tearDownAll(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  test('exercise catalog is broad, unique and stored in the sync snapshot', () {
    final exercises = GymRepository().getAllExercises();
    final ids = exercises.map((exercise) => exercise.id).toSet();
    final names = exercises.map((exercise) => exercise.name).toSet();

    expect(exercises.length, greaterThanOrEqualTo(70));
    expect(ids.length, exercises.length);
    expect(names.length, exercises.length);

    final groups = exercises.map((exercise) => exercise.muscleGroup).toSet();
    expect(
      groups,
      containsAll(<String>{
        'Peito',
        'Costas',
        'Pernas',
        'Ombros',
        'Bíceps',
        'Tríceps',
        'Abdômen',
      }),
    );

    final gym = LocalStorageService().read('gym') as Map;
    expect(gym['exerciseCatalogVersion'], 2);
    expect((gym['systemExercises'] as List).length, exercises.length);
  });

  test('gym sheet create, update and delete survive reload', () async {
    final repo = GymRepository();
    final exercise = GymExercise(
      id: 'crud-exercise',
      name: 'Exercício CRUD',
      muscleGroup: 'Teste',
      isCustom: true,
    );
    await repo.addCustomExercise(exercise);

    final sheet = GymWorkoutSheet(
      id: 'crud-sheet',
      name: 'Ficha CRUD',
      exercises: [
        GymWorkoutExercise(
          exercise: exercise,
          sets: [GymSet(reps: 10, weight: 20)],
        ),
      ],
    );
    await repo.addSheet(sheet);
    await repo.loadAll();
    expect(repo.sheets.any((item) => item.id == sheet.id), isTrue);

    await repo.updateSheet(
      GymWorkoutSheet(
        id: sheet.id,
        name: 'Ficha CRUD editada',
        exercises: sheet.exercises,
      ),
    );
    await repo.loadAll();
    expect(
      repo.sheets.singleWhere((item) => item.id == sheet.id).name,
      'Ficha CRUD editada',
    );

    await repo.deleteSheet(sheet.id);
    await repo.loadAll();
    expect(repo.sheets.any((item) => item.id == sheet.id), isFalse);
  });

  test('custom exercise create, update and delete survive reload', () async {
    final repo = GymRepository();
    final exercise = GymExercise(
      id: 'crud-custom-exercise',
      name: 'Rosca CRUD',
      muscleGroup: 'Bíceps',
      isCustom: true,
    );

    await repo.addCustomExercise(exercise);
    await repo.loadAll();
    expect(repo.customExercises.any((item) => item.id == exercise.id), isTrue);

    await repo.updateCustomExercise(
      GymExercise(
        id: exercise.id,
        name: 'Rosca CRUD editada',
        muscleGroup: 'Bíceps',
        isCustom: true,
      ),
    );
    await repo.loadAll();
    expect(
      repo.customExercises.singleWhere((item) => item.id == exercise.id).name,
      'Rosca CRUD editada',
    );

    await repo.deleteCustomExercise(exercise.id);
    await repo.loadAll();
    expect(repo.customExercises.any((item) => item.id == exercise.id), isFalse);
  });

  test('custom workout create, update and delete survive reload', () async {
    final repo = CustomPlanRepository();
    final workout = WorkoutSession(
      title: 'Plano CRUD',
      modality: ActivityModality.run,
      intervals: [
        WorkoutInterval(
          type: ActivityType.run,
          durationSeconds: 60,
          targetSpeedKph: 7.5,
          targetInclinePercent: 1.0,
          cue: 'Ritmo controlado',
        ),
      ],
    );

    await repo.addCustomWorkout(workout);
    await repo.loadCustomWorkouts();
    expect(repo.customWorkouts.single.title, 'Plano CRUD');
    expect(repo.customWorkouts.single.intervals.single.targetSpeedKph, 7.5);
    expect(
      repo.customWorkouts.single.intervals.single.targetInclinePercent,
      1.0,
    );
    expect(repo.customWorkouts.single.intervals.single.cue, 'Ritmo controlado');

    await repo.updateCustomWorkout(
      0,
      WorkoutSession(
        title: 'Plano CRUD editado',
        modality: ActivityModality.run,
        intervals: [
          WorkoutInterval(type: ActivityType.run, durationSeconds: 90),
        ],
      ),
    );
    await repo.loadCustomWorkouts();
    expect(repo.customWorkouts.single.title, 'Plano CRUD editado');

    await repo.removeCustomWorkout(0);
    await repo.loadCustomWorkouts();
    expect(repo.customWorkouts, isEmpty);
  });

  test(
    'gym presets start without arbitrary load and preserve rest on import',
    () async {
      final repo = GymRepository();
      final presets = repo.getPresetSheets();

      expect(presets, isNotEmpty);
      for (final preset in presets) {
        expect(preset.restBetweenSets, greaterThan(0));
        expect(preset.restBetweenExercises, greaterThan(0));
        for (final exercise in preset.exercises) {
          for (final set in exercise.sets) {
            expect(set.weight, 0.0);
          }
        }
      }

      final preset = presets.first;
      await repo.importPresetSheet(preset);
      await repo.loadAll();
      final imported = repo.sheets.singleWhere(
        (sheet) => sheet.name == preset.name,
      );
      expect(imported.restBetweenSets, preset.restBetweenSets);
      expect(imported.restBetweenExercises, preset.restBetweenExercises);
    },
  );

  test('shoe mutations and delete survive reload', () async {
    final repo = ShoeRepository();
    await repo.addShoe(
      Shoe(
        id: 'crud-shoe',
        name: 'Tênis CRUD',
        brand: 'Teste',
        maxMileageKm: 500,
      ),
    );
    await repo.addMileageToActiveShoe(12.5);
    await repo.loadShoes();
    expect(repo.shoes.single.mileageKm, 12.5);

    await repo.removeShoe('crud-shoe');
    await repo.loadShoes();
    expect(repo.shoes, isEmpty);
  });

  test('workout create and delete survive reload', () async {
    final repo = WorkoutRepository();
    await repo.addWorkout(
      Workout(
        title: 'CRUD_HISTORY_TEST',
        date: DateTime(2026, 10, 17, 12),
        totalSeconds: 600,
        distance: 1.5,
        path: const [],
      ),
    );
    await repo.loadWorkouts();
    expect(
      repo.workouts.any((item) => item.title == 'CRUD_HISTORY_TEST'),
      isTrue,
    );

    await repo.removeWorkoutsByTitlePrefix('CRUD_HISTORY_');
    await repo.loadWorkouts();
    expect(
      repo.workouts.any((item) => item.title == 'CRUD_HISTORY_TEST'),
      isFalse,
    );
  });

  test(
    'manual plan completion persists offline without duplicating records',
    () async {
      final repo = WorkoutRepository();
      const title = 'Semana 1 - Dia 1 - Adaptação';

      expect(
        await repo.completePlanSessionManually(
          title: title,
          modality: ActivityModality.treadmill,
        ),
        isTrue,
      );
      expect(
        await repo.completePlanSessionManually(
          title: title,
          modality: ActivityModality.treadmill,
        ),
        isFalse,
      );
      expect(LocalStorageService().isDirty, isTrue);
      await repo.loadWorkouts();

      final workout = repo.workouts.single;
      expect(workout.title, title);
      expect(workout.completedManually, isTrue);
      expect(workout.modality, ActivityModality.treadmill);
      expect(workout.totalSeconds, 0);
      expect(workout.distance, isNull);
      expect(workout.path, isEmpty);
      expect(workout.intervalsCompleted, isNull);
      expect(Workout.fromJson(workout.toJson()).completedManually, isTrue);

      await repo.removeWorkoutsByTitlePrefix(title);
      await repo.loadWorkouts();
      expect(repo.workouts, isEmpty);
    },
  );

  test(
    'manual completion does not duplicate an automatically tracked session',
    () async {
      final repo = WorkoutRepository();
      await repo.addWorkout(
        Workout(
          title: 'Semana 1 - Dia 1 - Adaptação',
          date: DateTime(2026, 10, 18),
          totalSeconds: 600,
          path: const [],
        ),
      );
      expect(
        await repo.completePlanSessionManually(
          title: 'Semana 1 - Dia 1 - Adaptação',
          modality: ActivityModality.treadmill,
        ),
        isFalse,
      );
      expect(repo.workouts, hasLength(1));
      expect(repo.workouts.single.completedManually, isFalse);
    },
  );

  test(
    'plan progress and reset are isolated even with identical session names',
    () async {
      final repo = WorkoutRepository();
      const sessionTitle = 'Semana 1 - Dia 1 - Base e técnica';
      final session = WorkoutSession(
        title: 'Dia 1 - Base e técnica',
        modality: ActivityModality.stationaryBike,
        intervals: [
          WorkoutInterval(type: ActivityType.run, durationSeconds: 60),
        ],
      );
      final firstPlan = TrainingPlan(
        title: 'Plano A',
        description: '',
        weeks: [
          Week(weekNumber: 1, focus: '', workouts: [session]),
        ],
      );

      expect(
        await repo.completePlanSessionManually(
          title: sessionTitle,
          modality: ActivityModality.stationaryBike,
          planTitle: firstPlan.title,
        ),
        isTrue,
      );
      expect(
        repo.isPlanSessionCompleted(
          planTitle: 'Plano B',
          title: sessionTitle,
          modality: ActivityModality.stationaryBike,
        ),
        isFalse,
      );
      expect(
        await repo.completePlanSessionManually(
          title: sessionTitle,
          modality: ActivityModality.stationaryBike,
          planTitle: 'Plano B',
        ),
        isTrue,
      );
      await repo.loadWorkouts();
      expect(repo.workouts.map((w) => w.planTitle).toSet(), {
        'Plano A',
        'Plano B',
      });

      await repo.removeWorkoutsForPlan(firstPlan);
      await repo.loadWorkouts();
      expect(repo.workouts, hasLength(1));
      expect(repo.workouts.single.planTitle, 'Plano B');
      expect(
        repo.isPlanSessionCompleted(
          planTitle: 'Plano A',
          title: sessionTitle,
          modality: ActivityModality.stationaryBike,
        ),
        isFalse,
      );
    },
  );

  test(
    'legacy treadmill sessions remain visible after modality migration',
    () async {
      final repo = WorkoutRepository();
      await repo.addWorkout(
        Workout(
          title: 'Semana 1 - Dia 1 - Adaptação',
          date: DateTime(2026, 10, 17),
          totalSeconds: 600,
          path: const [],
          modality: ActivityModality.run,
        ),
      );
      expect(
        repo.isPlanSessionCompleted(
          planTitle: '5 km na Esteira',
          title: 'Semana 1 - Dia 1 - Adaptação',
          modality: ActivityModality.treadmill,
        ),
        isTrue,
      );
      expect(repo.workouts.single.planTitle, isNull);
    },
  );

  test(
    'partial workout does not complete a session until manually marked',
    () async {
      final repo = WorkoutRepository();
      const sessionTitle = 'Semana 2 - Dia 1 - Intervalado';
      const planTitle = '5 km na Esteira';

      await repo.addWorkout(
        Workout(
          title: '$sessionTitle (Parcial)',
          date: DateTime(2026, 10, 18),
          totalSeconds: 180,
          path: const [],
          modality: ActivityModality.treadmill,
          planTitle: planTitle,
        ),
      );
      expect(
        repo.findPlanSessionCompletion(
          planTitle: planTitle,
          title: sessionTitle,
          modality: ActivityModality.treadmill,
        ),
        isNull,
      );

      expect(
        await repo.completePlanSessionManually(
          title: sessionTitle,
          modality: ActivityModality.treadmill,
          planTitle: planTitle,
        ),
        isTrue,
      );
      expect(
        repo
            .findPlanSessionCompletion(
              planTitle: planTitle,
              title: sessionTitle,
              modality: ActivityModality.treadmill,
            )
            ?.completedManually,
        isTrue,
      );
      expect(repo.workouts, hasLength(2));
    },
  );

  test('profile, goal and weekly routine updates survive reload', () async {
    await ProfileRepository().setName('Felipe CRUD');
    await GoalRepository().setWeeklyGoal(9.5);
    await WeeklyRoutineRepository().updateDay(
      WeeklyRoutineDay(dayIndex: 1, title: 'Segunda CRUD', type: 'custom'),
    );

    await ProfileRepository().load();
    await GoalRepository().loadGoal();
    await WeeklyRoutineRepository().load();

    expect(ProfileRepository().name, 'Felipe CRUD');
    expect(GoalRepository().weeklyGoalKm, 9.5);
    expect(WeeklyRoutineRepository().getDay(1).title, 'Segunda CRUD');
  });
}
