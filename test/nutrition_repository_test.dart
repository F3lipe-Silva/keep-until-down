import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/chicken_recipe_templates.dart';
import 'package:keepuntildown/models/nutrition.dart';
import 'package:keepuntildown/models/nutrition_goals.dart';
import 'package:keepuntildown/models/nutrition_templates.dart';
import 'package:keepuntildown/repositories/nutrition_repository.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();
  late Directory directory;
  final repository = NutritionRepository();
  final storage = LocalStorageService();

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('keep-nutrition-');
    await storage.initialize(directory: directory);
  });

  setUp(() async {
    await storage.switchToGuest();
    await storage.replaceActiveData({});
    await repository.load();
  });

  tearDownAll(() async {
    await directory.delete(recursive: true);
  });

  MealRecipe recipe(String id, String name, {double rice = 150}) => MealRecipe(
    id: id,
    name: name,
    servings: 2,
    preparationMinutes: 30,
    ingredients: [
      RecipeIngredient(name: 'Arroz', quantity: rice, unit: 'g'),
      const RecipeIngredient(name: 'Frango', quantity: 200, unit: 'g'),
    ],
    instructions: 'Cozinhe e sirva.',
  );

  test(
    'recipe CRUD persists and deleting also removes planned meals',
    () async {
      await repository.saveRecipe(recipe('r1', 'Marmita'));
      await repository.load();
      expect(repository.recipeById('r1')?.name, 'Marmita');

      await repository.setMeal(
        DateTime(2026, 10, 19),
        MealSlot.lunch,
        'r1',
        portions: 2,
      );
      await repository.saveRecipe(recipe('r1', 'Marmita alterada', rice: 160));
      await repository.load();
      expect(repository.recipeById('r1')?.name, 'Marmita alterada');
      expect(
        repository.mealFor(DateTime(2026, 10, 19), MealSlot.lunch)?.portions,
        2,
      );

      await repository.deleteRecipe('r1');
      await repository.load();
      expect(repository.recipeById('r1'), isNull);
      expect(repository.plannedMeals, isEmpty);
      expect((storage.read('nutrition') as Map)['plannedMeals'], isEmpty);
    },
  );

  test('meal edit replaces one slot and removing it survives reload', () async {
    await repository.saveRecipe(recipe('a', 'Almoço A'));
    await repository.saveRecipe(recipe('b', 'Almoço B'));
    final monday = DateTime(2026, 10, 19);
    await repository.setMeal(monday, MealSlot.lunch, 'a');
    await repository.setMeal(
      monday,
      MealSlot.lunch,
      'b',
      portions: 3,
      note: '  Levar marmita  ',
    );
    await repository.setMeal(monday, MealSlot.dinner, 'a');
    await repository.load();

    expect(repository.plannedMeals.length, 2);
    expect(repository.mealFor(monday, MealSlot.lunch)?.recipeId, 'b');
    expect(repository.mealFor(monday, MealSlot.lunch)?.note, 'Levar marmita');
    await repository.removeMeal(monday, MealSlot.lunch);
    await repository.load();
    expect(repository.mealFor(monday, MealSlot.lunch), isNull);
    expect(repository.mealFor(monday, MealSlot.dinner), isNotNull);
  });

  test(
    'shopping quantities use portions and do not include next week',
    () async {
      await repository.saveRecipe(recipe('one', 'Prato'));
      final monday = DateTime(2026, 10, 19);
      await repository.setMeal(monday, MealSlot.lunch, 'one', portions: 2);
      await repository.setMeal(
        monday.add(const Duration(days: 1)),
        MealSlot.dinner,
        'one',
        portions: 1,
      );
      await repository.setMeal(
        monday.add(const Duration(days: 7)),
        MealSlot.lunch,
        'one',
        portions: 4,
      );
      final list = repository.shoppingList(monday);
      expect(
        repository
            .shoppingList(monday.add(const Duration(days: 3)))
            .map((item) => '${item.name}:${item.quantity}'),
        list.map((item) => '${item.name}:${item.quantity}'),
      );

      expect(list.singleWhere((item) => item.name == 'Arroz').quantity, 225);
      expect(list.singleWhere((item) => item.name == 'Frango').quantity, 300);
      expect(
        repository
            .shoppingList(monday.add(const Duration(days: 7)))
            .singleWhere((item) => item.name == 'Arroz')
            .quantity,
        300,
      );
    },
  );

  test(
    'offline nutrition is isolated by account scope and merges guest data once',
    () async {
      await repository.saveRecipe(recipe('guest', 'Receita offline'));
      await storage.switchToUser('account-a');
      await repository.load();
      expect(repository.recipeById('guest'), isNotNull);

      await storage.switchToUser('account-b', mergeDirtyGuest: false);
      await repository.load();
      expect(repository.recipeById('guest'), isNull);

      await storage.switchToUser('account-a');
      await repository.load();
      expect(repository.recipeById('guest'), isNotNull);
    },
  );

  test(
    'shopping checks survive reloads and are isolated by week and account',
    () async {
      final monday = DateTime(2026, 10, 19);
      await repository.saveRecipe(recipe('check', 'Receita para compras'));
      await repository.setMeal(monday, MealSlot.lunch, 'check');
      final rice = repository
          .shoppingList(monday)
          .singleWhere((item) => item.name == 'Arroz');
      await repository.setShoppingItemChecked(monday, rice, true);
      await repository.load();
      expect(
        repository.checkedShoppingKeys(monday),
        contains(repository.shoppingItemKey(rice)),
      );
      expect(
        repository.checkedShoppingKeys(monday.add(const Duration(days: 7))),
        isEmpty,
      );

      await storage.switchToUser('different-account', mergeDirtyGuest: false);
      await repository.load();
      expect(repository.checkedShoppingKeys(monday), isEmpty);

      await storage.switchToGuest();
      await repository.load();
      await repository.deleteRecipe('check');
      await repository.load();
      expect(repository.checkedShoppingKeys(monday), isEmpty);
    },
  );

  test(
    'shopping list sums equivalent units and normalizes ingredient names',
    () async {
      final monday = DateTime(2026, 10, 19);
      await repository.saveRecipe(
        const MealRecipe(
          id: 'units',
          name: 'Arroz com água',
          ingredients: [
            RecipeIngredient(name: '  Arroz  ', quantity: 0.5, unit: 'kg'),
            RecipeIngredient(name: 'arroz', quantity: 250, unit: 'gramas'),
            RecipeIngredient(name: 'Água', quantity: 1, unit: 'litro'),
            RecipeIngredient(name: 'água', quantity: 500, unit: 'ml'),
          ],
        ),
      );
      await repository.setMeal(monday, MealSlot.lunch, 'units');
      final list = repository.shoppingList(monday);
      expect(list, hasLength(2));
      final rice = list.singleWhere((item) => item.unit == 'g');
      final water = list.singleWhere((item) => item.unit == 'ml');
      expect(rice.quantity, 750);
      expect(water.quantity, 1500);
    },
  );

  test(
    'weekly groceries convert cooked staples to dry buying amounts',
    () async {
      final monday = DateTime(2026, 10, 19);
      await repository.saveRecipe(
        const MealRecipe(
          id: 'cozidos',
          name: 'Marmita com macarrão',
          ingredients: [
            RecipeIngredient(name: 'Arroz cozido', quantity: 150, unit: 'g'),
            RecipeIngredient(name: 'Feijão cozido', quantity: 100, unit: 'g'),
            RecipeIngredient(name: 'Macarrão cozido', quantity: 150, unit: 'g'),
            RecipeIngredient(
              name: 'Filé de frango cru',
              quantity: 200,
              unit: 'g',
            ),
          ],
        ),
      );
      await repository.saveRecipe(
        const MealRecipe(
          id: 'crus',
          name: 'Ingredientes comprados crus',
          ingredients: [
            RecipeIngredient(name: 'Arroz cru', quantity: 50, unit: 'g'),
            RecipeIngredient(name: 'Feijão cru', quantity: 60, unit: 'g'),
            RecipeIngredient(
              name: 'Filé de peito de frango cru',
              quantity: 300,
              unit: 'g',
            ),
          ],
        ),
      );
      await repository.setMeal(monday, MealSlot.lunch, 'cozidos', portions: 2);
      await repository.setMeal(
        monday.add(const Duration(days: 3)),
        MealSlot.dinner,
        'crus',
      );
      final groceries = repository.shoppingList(monday);
      expect(groceries, hasLength(4));
      expect(groceries.singleWhere((i) => i.name == 'Arroz').quantity, 150);
      expect(groceries.singleWhere((i) => i.name == 'Feijão').quantity, 140);
      expect(groceries.singleWhere((i) => i.name == 'Macarrão').quantity, 100);
      expect(
        groceries
            .singleWhere((i) => i.name == 'Filé de peito de frango cru')
            .quantity,
        700,
      );
    },
  );

  test(
    'chicken recipes are available offline without import, and deletion sticks',
    () async {
      expect(storage.read('nutrition'), isNull);
      expect(storage.isDirty, isFalse);
      expect(chickenRecipeTemplates, hasLength(14));
      for (final template in chickenRecipeTemplates) {
        expect(repository.recipeById(template.id), isNotNull);
        expect(template.ingredients, isNotEmpty);
        expect(template.servings, 1);
        expect(template.instructions, isNotEmpty);
      }
      expect(
        repository.recipes.map((r) => r.id).toSet(),
        hasLength(repository.recipes.length),
      );
      expect(storage.isDirty, isFalse);
      await repository.saveRecipe(recipe('mine', 'Minha refeição'));
      await repository.load();
      expect(
        repository.recipes,
        hasLength(
          chickenRecipeTemplates.length + obsidianRecipeTemplates.length + 1,
        ),
      );
      expect(repository.recipeById('mine'), isNotNull);
      await repository.deleteRecipe('frango-economico-file-abobora');
      await repository.load();
      expect(repository.recipeById('frango-economico-file-abobora'), isNull);
      expect(
        repository.recipeById('frango-economico-file-acebolado-batata'),
        isNotNull,
      );
      expect(
        (storage.read('nutrition') as Map)['hiddenDefaultRecipeIds'],
        contains('frango-economico-file-abobora'),
      );
    },
  );

  test('editing one built-in recipe does not hide other defaults', () async {
    final original = repository.recipeById('frango-economico-file-abobora')!;
    await repository.saveRecipe(
      MealRecipe(
        id: original.id,
        name: 'Minha versão do frango com abóbora',
        ingredients: original.ingredients,
        instructions: original.instructions,
      ),
    );
    await repository.load();
    expect(
      repository.recipeById(original.id)?.name,
      'Minha versão do frango com abóbora',
    );
    expect(repository.recipes.where((r) => r.id == original.id), hasLength(1));
    expect(
      repository.recipeById('frango-economico-coxa-assada-mandioca'),
      isNotNull,
    );
  });

  test('built-in recipe exclusions stay within the current account', () async {
    const id = 'frango-economico-file-abobora';
    await repository.deleteRecipe(id);
    await storage.switchToUser(
      'account-with-own-recipes',
      mergeDirtyGuest: false,
    );
    await repository.load();
    expect(repository.recipeById(id), isNotNull);
    await repository.deleteRecipe(id);
    await storage.switchToGuest();
    await repository.load();
    expect(repository.recipeById(id), isNull);
    await storage.switchToUser('another-account', mergeDirtyGuest: false);
    await repository.load();
    expect(repository.recipeById(id), isNotNull);
  });

  test(
    'copying the prior week fills slots without replacing existing meals',
    () async {
      final source = DateTime(2026, 10, 19);
      final destination = source.add(const Duration(days: 7));
      await repository.saveRecipe(recipe('first', 'Prato A'));
      await repository.saveRecipe(recipe('second', 'Prato B'));
      await repository.setMeal(
        source,
        MealSlot.lunch,
        'first',
        portions: 3,
        note: 'Preparar cedo',
      );
      await repository.setMeal(
        source.add(const Duration(days: 2)),
        MealSlot.dinner,
        'second',
        note: 'Reaproveitar legumes',
      );
      await repository.setMeal(destination, MealSlot.lunch, 'second');

      expect(await repository.copyWeek(source, destination), 1);
      expect(await repository.copyWeek(source, destination), 0);
      await repository.load();
      expect(
        repository.mealFor(destination, MealSlot.lunch)?.recipeId,
        'second',
      );
      expect(
        repository
            .mealFor(destination.add(const Duration(days: 2)), MealSlot.dinner)
            ?.recipeId,
        'second',
      );
      expect(repository.plannedMeals, hasLength(4));
      expect(repository.mealFor(destination, MealSlot.lunch)?.note, '');
      expect(
        repository
            .mealFor(destination.add(const Duration(days: 2)), MealSlot.dinner)
            ?.note,
        'Reaproveitar legumes',
      );
    },
  );

  test('old saved meals without notes still load safely', () {
    final oldMeal = PlannedMeal.fromJson({
      'day': '2026-10-19',
      'slot': 'lunch',
      'recipeId': 'old',
      'portions': 2,
    });
    expect(oldMeal?.note, '');
    expect(oldMeal?.toJson()['note'], '');
  });

  test(
    'calorie and macro targets use one activity factor and balance to total',
    () {
      const base = NutritionProfile.obsidianReference;
      final targets = NutritionTargets.fromProfile(base);
      expect(targets.basalCalories, closeTo(1688.75, 0.01));
      expect(targets.dailyExpenditure, closeTo(2617.5625, 0.01));
      expect(targets.calories, 2370);
      expect(targets.proteinGrams, 172);
      expect(targets.fatGrams, 82);
      expect(targets.carbsGrams, 236);
      expect(
        targets.waterMl,
        2850 + 0,
      ); // 82 × 35 = 2870, rounded to nearest 50.
    },
  );

  test(
    'profile hydration and measurements survive edits, reload and account separation',
    () async {
      await repository.saveRecipe(recipe('preserved', 'Minha receita'));
      await repository.saveProfile(NutritionProfile.obsidianReference);
      await repository.setWater(DateTime(2026, 10, 17), 750);
      await repository.saveMeasurement(
        const BodyMeasurement(
          day: '2026-09-28',
          weightKg: 80,
          waistCm: 90,
          armCm: 37,
        ),
      );
      await repository.saveMeasurement(
        const BodyMeasurement(
          day: '2026-10-14',
          weightKg: 82,
          waistCm: 91,
          note: 'Após café',
        ),
      );
      await repository.load();
      expect(repository.recipeById('preserved'), isNotNull);
      expect(repository.profile!.weightKg, 82);
      expect(repository.measurements, hasLength(2));
      expect(repository.measurements.first.waistCm, 91);
      expect(repository.waterFor(DateTime(2026, 10, 17)), 750);

      await repository.deleteMeasurement('2026-09-28');
      await repository.setWater(DateTime(2026, 10, 17), 0);
      await repository.load();
      expect(repository.measurements, hasLength(1));
      expect(repository.waterFor(DateTime(2026, 10, 17)), 0);

      await storage.switchToUser(
        'profile-other-account',
        mergeDirtyGuest: false,
      );
      await repository.load();
      expect(repository.profile, isNull);
      expect(repository.measurements, isEmpty);
      expect(repository.recipeById('preserved'), isNull);
    },
  );

  test(
    'Obsidian recipes are bundled and keep personal recipes independent',
    () async {
      await repository.saveRecipe(recipe('personal', 'Refeição minha'));
      await repository.load();
      expect(
        repository.recipes,
        hasLength(
          obsidianRecipeTemplates.length + chickenRecipeTemplates.length + 1,
        ),
      );
      expect(repository.recipeById('personal'), isNotNull);
      final imported = repository.recipeById('obsidian-breakfast')!;
      expect(imported.calories, 593);
      expect(imported.proteinGrams, 38);
      await repository.deleteRecipe('obsidian-breakfast');
      await repository.load();
      expect(repository.recipeById('obsidian-breakfast'), isNull);
      expect(
        repository.recipes,
        hasLength(
          obsidianRecipeTemplates.length + chickenRecipeTemplates.length,
        ),
      );
    },
  );

  test(
    'existing older nutrition JSON remains valid and gains new keys on save',
    () async {
      await storage.write('nutrition', {
        'recipes': [recipe('old', 'Receita antiga').toJson()],
        'plannedMeals': [],
        'checkedShoppingItems': {},
      });
      await repository.load();
      expect(repository.profile, isNull);
      expect(repository.recipeById('old'), isNotNull);
      await repository.setWater(DateTime(2026, 10, 17), 250);
      await repository.load();
      expect(repository.recipeById('old'), isNotNull);
      expect(repository.waterFor(DateTime(2026, 10, 17)), 250);
    },
  );
}
