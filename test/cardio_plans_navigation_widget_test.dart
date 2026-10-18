import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/screens/planos_de_treino/planos_de_treino_screen.dart';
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
  });

  testWidgets(
    'início rápido centralizado e corrida/esteira em abas independentes',
    (tester) async {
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

      final corrida = tester.getRect(find.byKey(const ValueKey('quick-run')));
      final esteira = tester.getRect(
        find.byKey(const ValueKey('quick-treadmill')),
      );
      expect((corrida.left + esteira.right) / 2, closeTo(160, 0.1));
      expect(find.text('Editar atalhos'), findsOneWidget);

      // The top tabs scroll horizontally on narrow screens.
      await tester.drag(
        find.text('INICIAR ATIVIDADE').first,
        const Offset(-200, 0),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('PLANOS DE CARDIO'));
      await tester.pumpAndSettle();
      expect(find.text('Fundação 5 km • Corrida'), findsOneWidget);
      expect(find.text('5 km na Esteira'), findsOneWidget);

      final filterCorrida = find.ancestor(
        of: find.text('Corrida'),
        matching: find.byType(FilterChip),
      );
      await tester.tap(filterCorrida);
      await tester.pumpAndSettle();
      expect(find.text('Fundação 5 km • Corrida'), findsOneWidget);
      expect(find.text('5 km na Esteira'), findsNothing);

      final filterEsteira = find.ancestor(
        of: find.text('Esteira'),
        matching: find.byType(FilterChip),
      );
      await tester.drag(filterCorrida, const Offset(-210, 0));
      await tester.pumpAndSettle();
      await tester.tap(filterEsteira);
      await tester.pumpAndSettle();
      expect(find.text('Fundação 5 km • Corrida'), findsNothing);
      expect(find.text('5 km na Esteira'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
