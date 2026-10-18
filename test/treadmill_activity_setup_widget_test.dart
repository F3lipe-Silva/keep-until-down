import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/screens/corrida_ativa/run_setup_screen.dart';
import 'package:keepuntildown/theme/app_theme.dart';

void main() {
  testWidgets('iniciar atividade oferece esteira em vez de ergométrica', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const RunSetupScreen()),
    );
    await tester.pump();

    expect(find.text('Esteira'), findsOneWidget);
    expect(find.text('Ergométrica'), findsNothing);
    await tester.tap(find.text('Esteira'));
    await tester.pump();
    expect(find.text('INICIAR ESTEIRA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
