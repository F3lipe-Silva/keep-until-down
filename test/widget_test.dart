// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:keepuntildown/main.dart';

void main() {
  testWidgets('App loads and navigation bar is displayed', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the navigation bar destinations are displayed.
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Cardio'), findsOneWidget);
    expect(find.text('Academia'), findsOneWidget);
    expect(find.text('Nutrição'), findsOneWidget);
    // The profile now lives in the top bar, keeping the bottom menu lean.
    expect(find.text('Perfil'), findsNothing);
    expect(find.byKey(const ValueKey('profile-avatar')), findsOneWidget);
  });

  testWidgets('cardápio opens without overflow on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.byIcon(Icons.restaurant_menu_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Metas'), findsOneWidget);
    await tester.tap(find.text('Planejar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('0 de 28 refeições planejadas'), findsOneWidget);
    expect(find.textContaining('Segunda ·'), findsOneWidget);
    expect(find.textContaining('Domingo ·'), findsOneWidget);
    await tester.tap(find.text('Dia'));
    await tester.pumpAndSettle();
    expect(find.textContaining('0 de 4 refeições planejadas'), findsOneWidget);
    expect(find.text('Escolher receita'), findsNWidgets(4));

    await tester.tap(find.text('Receitas').last);
    await tester.pumpAndSettle();
    expect(find.text('Nova receita'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
