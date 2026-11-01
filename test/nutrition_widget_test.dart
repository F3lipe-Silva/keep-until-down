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

  testWidgets('choose a saved recipe in the UI and plan a meal', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const NutritionScreen()),
    );
    await tester.tap(find.text('Planejar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Receitas'));
    await tester.pumpAndSettle();
    expect(find.text('Marmita caseira'), findsOneWidget);
    await tester.tap(find.text('Nova receita'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome da receita'),
      'Arroz com legumes',
    );
    expect(find.text('Arroz com legumes'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(
      NutritionRepository().recipeById('marmita')?.name,
      'Marmita caseira',
    );
    await tester.tap(find.text('Cardápio').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dia'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Escolher receita').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escolher receita').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar receita'),
      'Marmita caseira',
    );
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma receita encontrada'), findsNothing);
    await tester.tap(find.widgetWithText(ListTile, 'Marmita caseira'));
    await tester.pumpAndSettle();
    expect(find.text('Selecionada: Marmita caseira'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Observação desta refeição (opcional)',
      ),
      'Levar marmita',
    );
    await tester.ensureVisible(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    // Drain the asynchronous local write before this test's fake-async zone
    // is disposed; the repository is a singleton reused by subsequent tests.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();

    expect(NutritionRepository().plannedMeals, hasLength(1));
    expect(find.text('• 75 g de Arroz'), findsOneWidget);
    expect(find.text('Levar marmita'), findsOneWidget);
    expect(find.text('Ver receita'), findsOneWidget);
    expect(find.textContaining('Planejado ('), findsNothing);
    await tester.ensureVisible(find.text('Ver receita'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver receita'));
    await tester.pumpAndSettle();
    expect(find.text('INGREDIENTES'), findsOneWidget);
    expect(find.text('MODO DE PREPARO'), findsOneWidget);
    Navigator.of(tester.element(find.text('INGREDIENTES'))).pop();
    await tester.pumpAndSettle();
    // Force a fresh tree to assert the persisted plan is read on re-entry.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const NutritionScreen()),
    );
    await tester.tap(find.text('Planejar'));
    await tester.pumpAndSettle();
    expect(find.text('Marmita caseira'), findsOneWidget);
    expect(find.text('Levar marmita'), findsOneWidget);
    await tester.tap(find.text('Dia'));
    await tester.pumpAndSettle();
    // A different recipe replaces the content of the same meal slot.
    await NutritionRepository().saveRecipe(
      const MealRecipe(
        id: 'salada',
        name: 'Salada colorida',
        ingredients: [
          RecipeIngredient(name: 'Tomate', quantity: 2, unit: 'un'),
        ],
      ),
    );
    await tester.ensureVisible(find.text('Marmita caseira'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marmita caseira'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.widgetWithText(TextField, 'Buscar receita'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Buscar receita'),
      'Salada colorida',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Salada colorida'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Substituir'));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    expect(NutritionRepository().plannedMeals, hasLength(1));
    expect(NutritionRepository().plannedMeals.single.recipeId, 'salada');
    expect(find.text('Salada colorida'), findsOneWidget);
    expect(find.text('• 2 un de Tomate'), findsOneWidget);
    expect(find.text('• 75 g de Arroz'), findsNothing);
    expect(find.text('Levar marmita'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await NutritionRepository().load();
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const NutritionScreen()),
    );
    await tester.tap(find.text('Planejar'));
    await tester.pumpAndSettle();
    expect(find.text('Salada colorida'), findsOneWidget);
    expect(find.text('Levar marmita'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
