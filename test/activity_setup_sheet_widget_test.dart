import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/activity_modality.dart';
import 'package:keepuntildown/models/workout_interval.dart';
import 'package:keepuntildown/screens/planos_de_treino/widgets/activity_setup_sheet.dart';
import 'package:keepuntildown/theme/app_theme.dart';

void main() {
  testWidgets('catalog setup sheet accepts typed duration and stretching', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<List<WorkoutInterval>?>? selection;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  selection = showActivitySetupSheet(
                    context,
                    title: 'Bicicleta Ergométrica',
                    description: 'Pedale no seu ritmo.',
                    badge: 'INDOOR',
                    modality: ActivityModality.stationaryBike,
                    isTimeOnly: true,
                    defaultMinutes: 30,
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    // Duration is not fixed: tap the big value and type another amount.
    await tester.tap(find.byKey(const ValueKey('activity-value-editor')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('value-input-field')),
      '45',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('45 min'), findsOneWidget);

    // Stretching minutes can also be typed instead of using 5 + 5.
    await tester.ensureVisible(
      find.byKey(const ValueKey('initial-stretch-minutes')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('initial-stretch-minutes')),
      '7',
    );
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('final-stretch-minutes')),
      '3',
    );
    await tester.pump();
    expect(
      find.text('Tempo total estimado: 55 min (10 min de alongamento).'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('INICIAR AGORA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INICIAR AGORA'));
    await tester.pumpAndSettle();

    final intervals = await selection;
    expect(intervals, isNotNull);
    expect(intervals!.length, 3);
    expect(intervals.first.durationSeconds, 7 * 60);
    expect(intervals[1].durationSeconds, 45 * 60);
    expect(intervals.last.durationSeconds, 3 * 60);
    expect(tester.takeException(), isNull);
  });
}
