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

  testWidgets('SettingsScreen toggles distance goal and updates repository', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    expect(GoalRepository().isDistanceGoalEnabled, isFalse);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('CONFIGURAÇÕES'), findsOneWidget);
    expect(find.text('Meta semanal de distância'), findsOneWidget);

    final switchFinder = find.byType(Switch);
    expect(switchFinder, findsOneWidget);

    await tester.tap(switchFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(GoalRepository().isDistanceGoalEnabled, isTrue);

    final listScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Sincronização na nuvem'),
      300,
      scrollable: listScrollable,
    );
    expect(find.text('ENTRAR OU CRIAR CONTA'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('ENTRAR OU CRIAR CONTA'),
      200,
      scrollable: listScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ENTRAR OU CRIAR CONTA'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar na conta'), findsOneWidget);
    expect(find.text('E-mail'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'email-invalido');
    await tester.tap(find.text('ENTRAR'));
    await tester.pumpAndSettle();
    expect(find.text('Informe um e-mail válido.'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Entrar na conta'), findsNothing);
  });
}
