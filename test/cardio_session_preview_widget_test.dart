import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/data_5km.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/data_run_5km.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/data_taf_treadmill.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/plan_detail_screen.dart';
import 'package:keepuntildown/models/training_plan.dart';
import 'package:keepuntildown/models/workout_interval.dart';
import 'package:keepuntildown/repositories/workout_repository.dart';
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
    await WorkoutRepository().loadWorkouts();
  });

  testWidgets('mostra o roteiro e os ajustes da esteira antes de iniciar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: PlanDetailScreen(plan: plan5km),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEMANA 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dia 1 - Adaptação'));
    await tester.pumpAndSettle();

    expect(find.text('COMO SERÁ O TREINO'), findsOneWidget);
    expect(find.text('Aquecimento'), findsOneWidget);
    expect(find.text('BLOCO 2 • REPETIR 6 VEZES'), findsOneWidget);
    expect(find.text('Corrida'), findsOneWidget);
    expect(find.text('Recuperação / caminhada'), findsOneWidget);
    expect(find.text('Velocidade 6,4 km/h'), findsOneWidget);
    expect(find.text('Velocidade 5,0 km/h'), findsNWidgets(2));
    expect(find.text('Desaquecimento'), findsOneWidget);
    expect(find.text('Iniciar treino'), findsOneWidget);
    expect(find.text('Marcar como concluído'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('plano TAF tem 24 semanas, sessões de até 30 min e alvo de 15 km/h', () {
    expect(planTafTreadmill.weeks.length, 24);

    for (final week in planTafTreadmill.weeks) {
      for (final session in week.workouts) {
        final totalSeconds = session.intervals.fold<int>(
          0,
          (sum, interval) => sum + interval.plannedDurationSeconds,
        );
        expect(
          totalSeconds,
          lessThanOrEqualTo(30 * 60),
          reason:
              'Semana ${week.weekNumber} / ${session.title} passou de 30 min',
        );
        for (final interval in session.intervals) {
          expect(interval.targetInclinePercent, isNull);
        }
      }
    }

    final finalTest = planTafTreadmill.weeks.last.workouts.last;
    expect(finalTest.title, contains('Teste TAF'));
    final testInterval = finalTest.intervals.firstWhere(
      (interval) => interval.type == ActivityType.run,
    );
    expect(testInterval.durationSeconds, 12 * 60);
    expect(testInterval.targetSpeedKph, 15.0);
  });

  testWidgets('plano TAF na esteira mostra intervalado sem inclinação', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: PlanDetailScreen(plan: planTafTreadmill),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEMANA 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dia 1 - Intervalado de velocidade'));
    await tester.pumpAndSettle();

    expect(find.text('BLOCO 2 • REPETIR 9 VEZES'), findsOneWidget);
    expect(find.textContaining('Inclinação'), findsNothing);
    expect(find.text('Velocidade 10,0 km/h'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('mostra a meta de 3,5 km no dia 3 da corrida', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: PlanDetailScreen(
          plan: TrainingPlan(
            title: plan5kmCorrida.title,
            description: plan5kmCorrida.description,
            weeks: [plan5kmCorrida.weeks[4]],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEMANA 5'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dia 3 - 5km'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dia 3 - 5km'));
    await tester.pumpAndSettle();

    expect(find.text('Dia 3 - 5km'), findsNWidgets(2));
    expect(find.text('10 min + 3,5 km'), findsNWidgets(2));
    expect(find.text('3,5 km'), findsOneWidget);
    expect(find.text('Corrida'), findsOneWidget);
    expect(find.text('Aquecimento'), findsOneWidget);
    expect(find.text('Desaquecimento'), findsOneWidget);
    expect(find.textContaining('Velocidade'), findsNothing);
    expect(find.text('Iniciar treino'), findsOneWidget);
    expect(find.text('Marcar como concluído'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
