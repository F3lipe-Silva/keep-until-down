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

  testWidgets(
    'profile reference is explicitly saved and hydration works offline',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 3000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.darkTheme, home: const NutritionScreen()),
      );
      expect(find.text('Configure seu perfil nutricional'), findsOneWidget);
      await tester.tap(find.text('Criar perfil e metas'));
      await tester.pumpAndSettle();
      expect(find.textContaining('referência do Obsidian'), findsOneWidget);
      await tester.tap(find.text('Salvar perfil e recalcular'));
      // Allow the persistence queue's real async I/O future to finish before
      // checking the route transition in Flutter's fake-async test clock.
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();
      expect(NutritionRepository().profile?.age, 31);
      expect(find.text('Macronutrientes diários'), findsOneWidget);
      await tester.tap(find.text('250 ml').last);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();
      expect(NutritionRepository().waterFor(DateTime.now()), 250);
      expect(tester.takeException(), isNull);
    },
  );
}
