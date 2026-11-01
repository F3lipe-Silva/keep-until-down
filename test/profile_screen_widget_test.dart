import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/repositories/profile_repository.dart';
import 'package:keepuntildown/repositories/shoe_repository.dart';
import 'package:keepuntildown/repositories/workout_repository.dart';
import 'package:keepuntildown/screens/perfil/perfil_screen.dart';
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
    await ProfileRepository().load();
    await WorkoutRepository().loadWorkouts();
    await ShoeRepository().loadShoes();
  });

  testWidgets('profile opens with a compact section navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const PerfilScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('PERFIL'), findsOneWidget);
    expect(find.text('Alex Rivera'), findsOneWidget);
    expect(find.text('SEU RESUMO'), findsOneWidget);
    expect(find.text('Resumo'), findsOneWidget);
    expect(find.text('Atividades'), findsOneWidget);
    expect(find.text('Tênis'), findsOneWidget);

    await tester.tap(find.text('Atividades'));
    await tester.pumpAndSettle();
    expect(find.text('HISTÓRICO DE ATIVIDADES'), findsOneWidget);
    expect(find.byTooltip('Ver histórico completo'), findsOneWidget);
    final activitiesError = tester.takeException();
    expect(activitiesError, isNull, reason: 'overflow na aba Atividades');

    await tester.tap(find.text('Tênis'));
    await tester.pumpAndSettle();
    expect(find.text('MEUS TÊNIS'), findsOneWidget);
    expect(find.text('ARMAZENAMENTO LOCAL'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'overflow na aba Tênis');

    await tester.tap(find.text('Resumo'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'overflow na aba Resumo');

    final listScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('RECORDES PESSOAIS'),
      300,
      scrollable: listScrollable,
    );
    expect(find.text('RECORDES PESSOAIS'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('CONQUISTAS'),
      300,
      scrollable: listScrollable,
    );
    expect(find.text('CONQUISTAS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
