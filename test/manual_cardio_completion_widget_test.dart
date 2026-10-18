import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/activity_modality.dart';
import 'package:keepuntildown/models/training_plan.dart';
import 'package:keepuntildown/models/workout_interval.dart';
import 'package:keepuntildown/repositories/workout_repository.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/plan_detail_screen.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
import 'package:keepuntildown/theme/app_theme.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _TestPathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<String?> getApplicationDocumentsPath() async =>
      Directory.systemTemp.path;

  @override
  Future<String?> getApplicationSupportPath() async =>
      Directory.systemTemp.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _TestPathProvider();
  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('kud-cardio-widget-');
    await LocalStorageService().initialize(directory: directory);
  });

  setUp(() async {
    await LocalStorageService().switchToGuest();
    await LocalStorageService().replaceActiveData({});
    await WorkoutRepository().loadWorkouts();
  });

  tearDownAll(() async {
    await directory.delete(recursive: true);
  });

  testWidgets('concluding a future treadmill session leaves previous pending', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final plan = TrainingPlan(
      title: 'Esteira teste',
      description: 'Plano de teste',
      weeks: [
        Week(
          weekNumber: 1,
          focus: 'Base',
          workouts: [
            for (final day in [1, 2])
              WorkoutSession(
                title: 'Dia $day',
                modality: ActivityModality.treadmill,
                intervals: [
                  WorkoutInterval(type: ActivityType.run, durationSeconds: 60),
                ],
              ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: PlanDetailScreen(plan: plan),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('SEMANA 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dia 2'));
    await tester.pumpAndSettle();

    expect(find.text('Iniciar treino'), findsOneWidget);
    expect(find.text('Marcar como concluído'), findsOneWidget);
    await tester.tap(find.text('Marcar como concluído'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    final repo = WorkoutRepository();
    expect(
      repo.isPlanSessionCompleted(
        planTitle: plan.title,
        title: 'Semana 1 - Dia 2',
        modality: ActivityModality.treadmill,
      ),
      isTrue,
    );
    expect(
      repo.isPlanSessionCompleted(
        planTitle: plan.title,
        title: 'Semana 1 - Dia 1',
        modality: ActivityModality.treadmill,
      ),
      isFalse,
    );
    expect(repo.workouts.single.completedManually, isTrue);
    expect(tester.takeException(), isNull);
  });
}
