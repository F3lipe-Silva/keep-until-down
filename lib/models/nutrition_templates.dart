import 'nutrition.dart';

/// Optional personal examples transcribed from the Obsidian meal plan.
/// Amounts describe one Felipe-sized portion, never a household grocery order.
/// Meats are weighed raw; rice, beans, pasta and potatoes are weighed cooked.
const List<MealRecipe> obsidianRecipeTemplates = [
  MealRecipe(
    id: 'obsidian-breakfast',
    name: 'Café reforçado · referência',
    servings: 1,
    preparationMinutes: 15,
    calories: 593,
    proteinGrams: 38,
    carbsGrams: 72,
    fatGrams: 18,
    instructions:
        'Pão integral, ovos, banana e leite desnatado. Se treinar muito cedo, divida o café em antes e depois do treino. Valores estimados.',
    ingredients: [
      RecipeIngredient(name: 'Pão integral', quantity: 75, unit: 'g'),
      RecipeIngredient(name: 'Ovos', quantity: 3, unit: 'un'),
      RecipeIngredient(name: 'Banana', quantity: 1, unit: 'un'),
      RecipeIngredient(name: 'Leite desnatado', quantity: 300, unit: 'ml'),
    ],
  ),
  MealRecipe(
    id: 'obsidian-lunch',
    name: 'Almoço do trabalho · estimativa',
    servings: 1,
    preparationMinutes: 0,
    calories: 608,
    proteinGrams: 57,
    carbsGrams: 61,
    fatGrams: 18,
    instructions:
        'Referência para almoço fornecido no trabalho. Quantidades e macros podem variar conforme o que for servido. Arroz e feijão cozidos, proteína pesada crua quando possível.',
    ingredients: [
      RecipeIngredient(
        name: 'Frango cru (referência)',
        quantity: 200,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Arroz cozido', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Feijão cozido', quantity: 100, unit: 'g'),
      RecipeIngredient(name: 'Verdura refogada', quantity: 100, unit: 'g'),
      RecipeIngredient(name: 'Azeite', quantity: 13, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'obsidian-snack',
    name: 'Lanche de ovos e frutas · referência',
    servings: 1,
    preparationMinutes: 10,
    calories: 422,
    proteinGrams: 18,
    carbsGrams: 50,
    fatGrams: 19,
    instructions:
        'Cozinhe os ovos com antecedência. Frutas da estação e castanhas ou pasta de amendoim; macros aproximados.',
    ingredients: [
      RecipeIngredient(name: 'Ovos', quantity: 2, unit: 'un'),
      RecipeIngredient(name: 'Fruta da estação', quantity: 2, unit: 'un'),
      RecipeIngredient(name: 'Castanhas', quantity: 15, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'obsidian-dinner-a',
    name: 'Frango, arroz e feijão · referência',
    servings: 1,
    preparationMinutes: 35,
    calories: 692,
    proteinGrams: 68,
    carbsGrams: 65,
    fatGrams: 19,
    instructions:
        'Frango pesado cru. Arroz e feijão pesados cozidos. Refeição do plano de referência; calorias e macros são estimativas, inclusive do azeite.',
    ingredients: [
      RecipeIngredient(name: 'Filé de frango cru', quantity: 250, unit: 'g'),
      RecipeIngredient(name: 'Arroz cozido', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Feijão cozido', quantity: 100, unit: 'g'),
      RecipeIngredient(name: 'Verdura refogada', quantity: 100, unit: 'g'),
      RecipeIngredient(name: 'Azeite', quantity: 13, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'obsidian-dinner-b',
    name: 'Macarrão com frango · referência',
    servings: 1,
    preparationMinutes: 30,
    instructions:
        'Pese o frango cru e o macarrão cozido. Misture frango desfiado, molho e salada. Ajuste temperos e azeite utilizados.',
    ingredients: [
      RecipeIngredient(name: 'Macarrão cozido', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Filé de frango cru', quantity: 250, unit: 'g'),
      RecipeIngredient(name: 'Molho de tomate', quantity: 40, unit: 'g'),
      RecipeIngredient(name: 'Tomate', quantity: 120, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'obsidian-dinner-c',
    name: 'Carne moída com batata · referência',
    servings: 1,
    preparationMinutes: 35,
    instructions:
        'Carne moída pesada crua e batata pesada cozida. Pode substituir carne por frango e ajustar macros.',
    ingredients: [
      RecipeIngredient(name: 'Carne moída crua', quantity: 200, unit: 'g'),
      RecipeIngredient(name: 'Batata cozida', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Legumes', quantity: 100, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'obsidian-dinner-d',
    name: 'Macarrão com carne moída · referência',
    servings: 1,
    preparationMinutes: 35,
    instructions:
        'Carne pesada crua, macarrão cozido. Use molho simples e acompanhe com salada.',
    ingredients: [
      RecipeIngredient(name: 'Macarrão cozido', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Carne moída crua', quantity: 200, unit: 'g'),
      RecipeIngredient(name: 'Molho de tomate', quantity: 40, unit: 'g'),
      RecipeIngredient(name: 'Salada crua', quantity: 120, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'obsidian-dinner-e',
    name: 'Contrafilé com arroz · ocasional',
    servings: 1,
    preparationMinutes: 35,
    instructions:
        'Opção mais cara, sugerida até duas vezes por mês no documento. Troque por frango quando preferir.',
    ingredients: [
      RecipeIngredient(name: 'Contrafilé cru', quantity: 200, unit: 'g'),
      RecipeIngredient(name: 'Arroz cozido', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Feijão cozido', quantity: 100, unit: 'g'),
      RecipeIngredient(name: 'Legumes', quantity: 100, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'obsidian-dinner-f',
    name: 'Frango com batata · referência',
    servings: 1,
    preparationMinutes: 35,
    instructions: 'Frango pesado cru, batata cozida. Acompanhe com verduras.',
    ingredients: [
      RecipeIngredient(name: 'Filé de frango cru', quantity: 250, unit: 'g'),
      RecipeIngredient(name: 'Batata cozida', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Verdura refogada', quantity: 100, unit: 'g'),
    ],
  ),
];
