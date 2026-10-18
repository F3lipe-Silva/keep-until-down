import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/activity_modality.dart';
import 'package:keepuntildown/models/workout_interval.dart';
import 'package:keepuntildown/screens/corrida_ativa/corrida_ativa_screen.dart';
import 'package:keepuntildown/theme/app_theme.dart';

void main() {
  testWidgets(
    'pre-workout options and start stay accessible on a small phone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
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
                    selection = CorridaAtivaScreen.showPreWorkoutDialog(
                      context,
                      'Corrida intervalada',
                      List.generate(
                        14,
                        (_) => WorkoutInterval(
                          type: ActivityType.run,
                          durationSeconds: 60,
                        ),
                      ),
                      ActivityModality.run,
                    );
                  },
                  child: const Text('Ver treino'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Ver treino'));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceChip), findsNWidgets(4));
      for (final label in ['Ambos', 'Inicial', 'Final', 'Nenhum']) {
        final center = tester.getCenter(find.text(label));
        expect(center.dx, inInclusiveRange(0.0, 360.0));
        expect(center.dy, inInclusiveRange(0.0, 640.0));
      }

      await tester.tap(find.text('Nenhum'));
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('INICIAR')).dy, lessThan(640));
      await tester.tap(find.text('INICIAR'));
      await tester.pumpAndSettle();
      expect((await selection)?.length, 14);
      expect(tester.takeException(), isNull);
    },
  );
}
