import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/screens/planos_de_treino/planos_de_treino_screen.dart';
import 'package:keepuntildown/repositories/goal_repository.dart';
import 'package:keepuntildown/repositories/custom_plan_repository.dart';
import 'package:keepuntildown/repositories/profile_repository.dart';
import 'package:keepuntildown/repositories/workout_repository.dart';
import 'package:keepuntildown/repositories/gym_repository.dart';
import 'package:keepuntildown/repositories/quick_activity_repository.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
import 'package:keepuntildown/services/storage_persistence.dart';
import 'package:keepuntildown/theme/app_theme.dart';

class _MemoryStorage implements StoragePersistence {
  String? content;

  @override
  Future<String?> read() async => content;

  @override
  Future<void> write(String data) async => content = data;
}

void main() {
  setUpAll(() async {
    await LocalStorageService().initialize(storage: _MemoryStorage());
  });

  setUp(() async {
    await LocalStorageService().switchToGuest();
    await LocalStorageService().replaceActiveData({});
    await GoalRepository().loadGoal();
    await ProfileRepository().load();
    await WorkoutRepository().loadWorkouts();
    await GymRepository().loadAll();
    await QuickActivityRepository().load();
    await CustomPlanRepository().loadCustomWorkouts();
  });

  test(
    'GoalRepository distance goal is disabled by default and can be toggled',
    () async {
      expect(GoalRepository().isDistanceGoalEnabled, isFalse);

      await GoalRepository().setDistanceGoalEnabled(true);
      expect(GoalRepository().isDistanceGoalEnabled, isTrue);

      // Verify persistence
      await GoalRepository().loadGoal();
      expect(GoalRepository().isDistanceGoalEnabled, isTrue);

      await GoalRepository().setDistanceGoalEnabled(false);
      expect(GoalRepository().isDistanceGoalEnabled, isFalse);
    },
  );

  testWidgets(
    'PlanosDeTreinoScreen shows catalog in two columns and opens setup sheet',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const PlanosDeTreinoScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // The quick setup no longer duplicates the catalog link.
      expect(find.text('Ver todos os exercícios de cardio'), findsNothing);

      // Navigate to the catalog tab (the tab strip is horizontally scrollable).
      final allExercisesTab = find.byKey(const ValueKey('cardio-tab-2'));
      await tester.ensureVisible(allExercisesTab);
      await tester.pumpAndSettle();
      await tester.tap(allExercisesTab);
      await tester.pumpAndSettle();

      expect(find.text('TODOS OS EXERCÍCIOS'), findsAtLeast(1));
      expect(find.text('Corrida ao Ar Livre'), findsOneWidget);
      expect(find.text('Caminhada'), findsOneWidget);
      expect(find.text('Esteira'), findsOneWidget);
      expect(find.text('Bicicleta Ergométrica'), findsOneWidget);
      expect(find.text('Pular Corda'), findsOneWidget);
      expect(find.text('Prancha Isométrica'), findsOneWidget);

      // The catalog no longer exposes a standalone configure action.
      expect(find.text('CONFIGURAR'), findsNothing);

      // Tapping a card opens its own setup sheet (time/distance + stretching).
      await tester.tap(
        find.byKey(const ValueKey('activity-card-stationaryBike')),
      );
      await tester.pumpAndSettle();
      expect(find.text('DURAÇÃO'), findsOneWidget);
      expect(find.text('ALONGAMENTO'), findsOneWidget);
      expect(find.text('INICIAR AGORA'), findsOneWidget);
      expect(find.text('Bicicleta Ergométrica'), findsNWidgets(2));

      // Close the setup sheet so the route does not leak into another test.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('INICIAR AGORA'), findsNothing);

      // Dispose the screen inside the test so pending async loads finish here
      // instead of leaking into the next test's binding.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('catalog grid and setup sheet fit a compact phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const PlanosDeTreinoScreen(),
      ),
    );
    await tester.pumpAndSettle();

    final allExercisesTab = find.byKey(const ValueKey('cardio-tab-2'));
    await tester.ensureVisible(allExercisesTab);
    await tester.pumpAndSettle();
    await tester.tap(allExercisesTab);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    final plankCard = find.byKey(const ValueKey('activity-card-plank'));
    await tester.ensureVisible(plankCard);
    await tester.pumpAndSettle();
    await tester.tap(plankCard);
    await tester.pumpAndSettle();

    expect(find.text('INICIAR AGORA'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
  });
}
