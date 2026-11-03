import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/screens/academia/active_gym_screen.dart';

void main() {
  for (final decimal in [true, false]) {
    testWidgets(
      decimal
          ? 'weight accepts only dot decimals'
          : 'reps accept only integers',
      (tester) async {
        var saved = '';
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: GymActiveInput(
                value: '',
                label: decimal ? 'KG' : 'REPS',
                placeholder: '',
                allowDecimal: decimal,
                isCompleted: false,
                onChanged: (value) => saved = value,
              ),
            ),
          ),
        );
        final field = find.byType(TextFormField);
        final valid = decimal ? '12.75' : '12';
        await tester.enterText(field, valid);
        expect(saved, valid);
        for (final invalid in [
          '12,5',
          'abc',
          '-1',
          '1.2.3',
          '1e3',
          'NaN',
          if (!decimal) '12.5',
        ]) {
          await tester.enterText(field, invalid);
          await tester.pump();
          expect(saved, valid);
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .controller
                .text,
            valid,
          );
          expect(
            find.text(decimal ? 'Use ponto: 12.5' : 'Use apenas inteiros'),
            findsOneWidget,
          );
        }
        await tester.enterText(field, '20');
        await tester.pump();
        expect(saved, '20');
        expect(
          find.text(decimal ? 'Use ponto: 12.5' : 'Use apenas inteiros'),
          findsNothing,
        );
        await tester.enterText(field, '');
        expect(saved, '');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
