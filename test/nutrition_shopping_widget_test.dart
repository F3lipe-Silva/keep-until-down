import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/nutrition.dart';
import 'package:keepuntildown/repositories/nutrition_repository.dart';
import 'package:keepuntildown/screens/nutrition/nutrition_screen.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
import 'package:keepuntildown/services/storage_persistence.dart';
import 'package:keepuntildown/theme/app_theme.dart';

class _MemoryPersistence implements StoragePersistence {
  String? content;

  @override
  Future<String?> read() async => content;

  @override
  Future<void> write(String value) async {
    content = value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await LocalStorageService().initialize(storage: _MemoryPersistence());
    await LocalStorageService().switchToGuest();
    await LocalStorageService().replaceActiveData({});
    await NutritionRepository().load();
  });

  testWidgets('weekly groceries add seven days and display kilograms', (
    tester,
  ) async {
    final today = DateTime.now();
    final monday = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: today.weekday - DateTime.monday));

    // Await the queued persistence writes on the real asynchronous clock.
    await tester.runAsync(() async {
      for (var i = 0; i < 7; i++) {
        await NutritionRepository().setMeal(
          monday.add(Duration(days: i)),
          MealSlot.lunch,
          'frango-economico-file-acebolado-batata',
        );
      }
    });

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const NutritionScreen()),
    );
    await tester.tap(find.text('Cardápio').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compras'));
    await tester.pumpAndSettle();
    expect(find.text('7 de 7 dias com refeições escolhidas'), findsOneWidget);
    expect(find.text('Frango e proteínas'), findsOneWidget);
    expect(find.text('Hortifruti'), findsOneWidget);
    expect(find.text('Filé de peito de frango cru'), findsOneWidget);
    expect(find.text('1,4 kg'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
