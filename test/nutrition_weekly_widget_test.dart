import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/nutrition.dart';
import 'package:keepuntildown/repositories/nutrition_repository.dart';
import 'package:keepuntildown/screens/nutrition/nutrition_screen.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
import 'package:keepuntildown/services/storage_persistence.dart';
import 'package:keepuntildown/theme/app_theme.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<String?> getApplicationDocumentsPath() async =>
      Directory.systemTemp.path;
  @override
  Future<String?> getApplicationSupportPath() async =>
      Directory.systemTemp.path;
  @override
  Future<String?> getTemporaryPath() async => Directory.systemTemp.path;
}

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
    PathProviderPlatform.instance = _FakePathProvider();
    await LocalStorageService().initialize(storage: _MemoryPersistence());
  });

  setUp(() async {
    await LocalStorageService().switchToGuest();
    await LocalStorageService().replaceActiveData({});
    await NutritionRepository().load();
    await NutritionRepository().saveRecipe(
      const MealRecipe(
        id: 'marmita',
        name: 'Marmita caseira',
        servings: 2,
        ingredients: [
          RecipeIngredient(name: 'Arroz', quantity: 150, unit: 'g'),
        ],
      ),
    );
  });

  testWidgets('weekly overview shows all days and edits a different day', (
    tester,
  ) async {
    final today = DateTime.now();
    final monday = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: today.weekday - DateTime.monday));
    final thursday = monday.add(const Duration(days: 3));

    await tester.runAsync(() async {
      await NutritionRepository().setMeal(
        monday,
        MealSlot.breakfast,
        'marmita',
        note: 'Deixar pronto cedo',
      );
      await NutritionRepository().setMeal(
        thursday,
        MealSlot.dinner,
        'obsidian-dinner-a',
        note: 'Preparar duas marmitas',
      );
    });

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const NutritionScreen()),
    );
    await tester.tap(find.text('Cardápio').first);
    await tester.pumpAndSettle();
    for (final name in [
      'Segunda',
      'Terça',
      'Quarta',
      'Quinta',
      'Sexta',
      'Sábado',
      'Domingo',
    ]) {
      expect(find.textContaining('$name ·'), findsOneWidget);
    }
    expect(find.textContaining('2 de 28 refeições planejadas'), findsOneWidget);
    expect(find.text('Deixar pronto cedo'), findsOneWidget);
    expect(find.text('Preparar duas marmitas'), findsOneWidget);

    final chosenRecipe = find.text('Frango, arroz e feijão · referência');
    await tester.ensureVisible(chosenRecipe);
    await tester.pumpAndSettle();
    await tester.tap(chosenRecipe);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Jantar · ${thursday.day.toString().padLeft(2, '0')}/${thursday.month.toString().padLeft(2, '0')}',
      ),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar receita'),
      'Marmita caseira',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Marmita caseira'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Substituir'));
    await tester.tap(find.text('Substituir'));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();

    final repo = NutritionRepository();
    expect(repo.mealFor(thursday, MealSlot.dinner)?.recipeId, 'marmita');
    expect(
      repo.mealFor(thursday, MealSlot.dinner)?.note,
      'Preparar duas marmitas',
    );
    expect(repo.mealFor(monday, MealSlot.breakfast)?.recipeId, 'marmita');
    expect(
      repo.mealFor(monday, MealSlot.breakfast)?.note,
      'Deixar pronto cedo',
    );
    expect(find.textContaining('2 de 28 refeições planejadas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
