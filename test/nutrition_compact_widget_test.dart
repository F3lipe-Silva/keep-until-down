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

  testWidgets('meal selector confirms a recipe on a compact phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const NutritionScreen()),
    );
    await tester.tap(find.text('Cardápio').first);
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
    await tester.tap(find.widgetWithText(ListTile, 'Marmita caseira'));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(FilledButton, 'Adicionar');
    expect(confirm, findsOneWidget);
    expect(tester.getCenter(confirm).dy, lessThan(640));
    await tester.tap(confirm);
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pumpAndSettle();
    expect(NutritionRepository().plannedMeals, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
