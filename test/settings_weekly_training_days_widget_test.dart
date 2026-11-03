import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/repositories/goal_repository.dart';
import 'package:keepuntildown/repositories/gym_repository.dart';
import 'package:keepuntildown/repositories/profile_repository.dart';
import 'package:keepuntildown/repositories/quick_activity_repository.dart';
import 'package:keepuntildown/repositories/workout_repository.dart';
import 'package:keepuntildown/screens/settings/settings_screen.dart';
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
  });

  testWidgets('SettingsScreen edits the weekly training target', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    expect(GoalRepository().weeklyTrainingDays, 4);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Meta semanal de treinos'), findsOneWidget);
    expect(find.text('4 dias por semana • 3 de descanso'), findsOneWidget);

    await tester.tap(find.text('Meta semanal de treinos'));
    await tester.pumpAndSettle();

    expect(
      find.text('Quantos dias você vai treinar por semana?'),
      findsOneWidget,
    );
    expect(find.byType(ChoiceChip), findsNWidgets(7));
    expect(
      find.text(
        '3 dia(s) de descanso por semana. '
        'Se passar desse limite, a sequência da semana zera.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ChoiceChip, '5'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '2 dia(s) de descanso por semana. '
        'Se passar desse limite, a sequência da semana zera.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'SALVAR'));
    await tester.pumpAndSettle();

    expect(GoalRepository().weeklyTrainingDays, 5);
    expect(find.text('5 dias por semana • 2 de descanso'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
