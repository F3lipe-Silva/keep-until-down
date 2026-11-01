import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/nutrition.dart';
import 'package:keepuntildown/models/nutrition_goals.dart';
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

  testWidgets(
    'daily macro and calorie tracking shows filled and remaining values',
    (tester) async {
      final today = DateTime.now();
      final repo = NutritionRepository();

      await tester.runAsync(() async {
        // Configura perfil de referência para metas
        await repo.saveProfile(NutritionProfile.obsidianReference);

        // Salva uma refeição de teste com macros conhecidos
        const recipe = MealRecipe(
          id: 'teste-fitness',
          name: 'Frango com arroz teste',
          calories: 500,
          proteinGrams: 40,
          carbsGrams: 60,
          fatGrams: 10,
          servings: 1,
          ingredients: [
            RecipeIngredient(
              name: 'Filé de peito de frango cru',
              quantity: 200,
              unit: 'g',
            ),
          ],
        );
        await repo.saveRecipe(recipe);
        await repo.setMeal(today, MealSlot.lunch, recipe.id);
      });

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.darkTheme, home: const NutritionScreen()),
      );
      await tester.tap(find.text('Planejar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dia'));
      await tester.pumpAndSettle();

      // Valida que o painel diário exibe calorias e macros
      expect(find.textContaining('500 /'), findsOneWidget);
      expect(find.textContaining('Faltam'), findsWidgets);
      expect(find.text('Proteína'), findsOneWidget);
      expect(find.text('Carboidratos'), findsOneWidget);
      expect(find.text('Gorduras'), findsOneWidget);

      // Valida aba de compras exibindo apenas quantidades físicas dos alimentos (sem valores em R$)
      await tester.tap(find.text('Compras'));
      await tester.pumpAndSettle();
      expect(find.text('Filé de peito de frango cru'), findsOneWidget);
      expect(find.text('200 g'), findsOneWidget);
      expect(find.textContaining('R\$'), findsNothing);

      // Valida aba dedicada de Ingredientes separada de Receitas
      await tester.tap(find.text('Ingredientes'));
      await tester.pumpAndSettle();
      expect(find.text('Novo ingrediente'), findsOneWidget);
      expect(find.text('Arroz cozido'), findsOneWidget);
      expect(find.text('Feijão cozido'), findsOneWidget);
    },
  );
}
