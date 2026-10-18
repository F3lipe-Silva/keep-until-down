import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/activity_modality.dart';
import 'package:keepuntildown/repositories/quick_activity_repository.dart';
import 'package:keepuntildown/screens/corrida_ativa/widgets/quick_activity_selector.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
import 'package:keepuntildown/services/storage_persistence.dart';
import 'package:keepuntildown/theme/app_theme.dart';

class _MemoryStorage implements StoragePersistence {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String data) async => value = data;
}

void main() {
  setUpAll(() async {
    await LocalStorageService().initialize(storage: _MemoryStorage());
    await LocalStorageService().switchToGuest();
    await LocalStorageService().write(
      QuickActivityRepository.storageKey,
      QuickActivityRepository.defaults.map((e) => e.name).toList(),
      markDirty: false,
    );
  });

  testWidgets('atalhos centralizados em tela pequena e salvos offline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget screen() => MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: Center(
          child: QuickActivitySelector(
            selected: ActivityModality.run,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('Corrida'), findsOneWidget);
    expect(find.text('Caminhada'), findsOneWidget);
    expect(find.text('Esteira'), findsOneWidget);
    final first = tester.getRect(find.byKey(const ValueKey('quick-run')));
    final last = tester.getRect(find.byKey(const ValueKey('quick-treadmill')));
    expect((first.left + last.right) / 2, closeTo(160, 0.1));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Editar atalhos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shortcut-choice-run')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shortcut-choice-walk')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('shortcut-choice-jumpRope')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('shortcut-choice-stationaryBike')),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('(3/3)'), findsOneWidget);
    expect(find.textContaining('2. Pular Corda'), findsOneWidget);
    expect(find.textContaining('3. Bicicleta'), findsOneWidget);
    await tester.tap(find.text('SALVAR ATALHOS'));
    await tester.pumpAndSettle();
    await tester.pump();
    // Verify the asynchronous save has completed before inspecting the UI.
    await tester.runAsync(() async {
      for (var i = 0; i < 10; i++) {
        final saved = await QuickActivityRepository().load();
        if (saved.contains(ActivityModality.jumpRope)) return;
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
    await tester.pumpAndSettle();

    expect(find.text('Pular Corda'), findsOneWidget);
    expect(find.text('Bicicleta'), findsOneWidget);
    expect(find.text('Esteira'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(await QuickActivityRepository().load(), [
      ActivityModality.treadmill,
      ActivityModality.jumpRope,
      ActivityModality.stationaryBike,
    ]);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('Pular Corda'), findsOneWidget);
    expect(find.text('Bicicleta'), findsOneWidget);
    expect(find.text('Corrida'), findsNothing);
  });
}
