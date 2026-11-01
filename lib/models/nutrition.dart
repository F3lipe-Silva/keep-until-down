class RecipeIngredient {
  final String name;
  final double quantity;
  final String unit;

  const RecipeIngredient({
    required this.name,
    required this.quantity,
    required this.unit,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'quantity': quantity,
    'unit': unit,
  };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) =>
      RecipeIngredient(
        name: (json['name'] as String?) ?? '',
        quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
        unit: (json['unit'] as String?) ?? 'un',
      );
}

class MealRecipe {
  final String id;
  final String name;
  final String instructions;
  final int servings;
  final int preparationMinutes;
  final List<RecipeIngredient> ingredients;

  /// Optional nutrition estimates for ONE serving, never the whole recipe.
  final double? calories;
  final double? proteinGrams;
  final double? carbsGrams;
  final double? fatGrams;

  const MealRecipe({
    required this.id,
    required this.name,
    this.instructions = '',
    this.servings = 1,
    this.preparationMinutes = 0,
    this.ingredients = const [],
    this.calories,
    this.proteinGrams,
    this.carbsGrams,
    this.fatGrams,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'instructions': instructions,
    'servings': servings,
    'preparationMinutes': preparationMinutes,
    'ingredients': ingredients.map((e) => e.toJson()).toList(),
    'calories': calories,
    'proteinGrams': proteinGrams,
    'carbsGrams': carbsGrams,
    'fatGrams': fatGrams,
  };

  factory MealRecipe.fromJson(Map<String, dynamic> json) => MealRecipe(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
    instructions: (json['instructions'] as String?) ?? '',
    servings: (json['servings'] as num?)?.toInt() ?? 1,
    preparationMinutes: (json['preparationMinutes'] as num?)?.toInt() ?? 0,
    calories: (json['calories'] as num?)?.toDouble(),
    proteinGrams: (json['proteinGrams'] as num?)?.toDouble(),
    carbsGrams: (json['carbsGrams'] as num?)?.toDouble(),
    fatGrams: (json['fatGrams'] as num?)?.toDouble(),
    ingredients:
        (json['ingredients'] as List?)
            ?.whereType<Map>()
            .map(
              (item) =>
                  RecipeIngredient.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList() ??
        const [],
  );
}

enum MealSlot {
  breakfast('Café da manhã'),
  lunch('Almoço'),
  snack('Lanche'),
  dinner('Jantar');

  final String label;
  const MealSlot(this.label);
}

String mealDateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class PlannedMeal {
  final String day;
  final MealSlot slot;
  final String recipeId;
  final int portions;
  final String note;

  const PlannedMeal({
    required this.day,
    required this.slot,
    required this.recipeId,
    this.portions = 1,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
    'day': day,
    'slot': slot.name,
    'recipeId': recipeId,
    'portions': portions,
    'note': note,
  };

  static PlannedMeal? fromJson(Map<String, dynamic> json) {
    final name = json['slot'];
    final slot = MealSlot.values.where((item) => item.name == name).firstOrNull;
    final day = json['day'];
    final recipeId = json['recipeId'];
    if (slot == null ||
        day is! String ||
        recipeId is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) {
      return null;
    }
    return PlannedMeal(
      day: day,
      slot: slot,
      recipeId: recipeId,
      portions: ((json['portions'] as num?)?.toInt() ?? 1).clamp(1, 100),
      note: json['note'] is String ? json['note'] as String : '',
    );
  }
}

class ShoppingIngredient {
  final String name;
  final double quantity;
  final String unit;

  const ShoppingIngredient({
    required this.name,
    required this.quantity,
    required this.unit,
  });
}

class IngredientItem {
  final String name;
  final String category;
  final String defaultUnit;
  final double defaultQuantity;
  final double? calories;
  final double? proteinGrams;
  final double? carbsGrams;
  final double? fatGrams;
  final bool isCustom;

  const IngredientItem({
    required this.name,
    this.category = 'Outros',
    this.defaultUnit = 'g',
    this.defaultQuantity = 100,
    this.calories,
    this.proteinGrams,
    this.carbsGrams,
    this.fatGrams,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'defaultUnit': defaultUnit,
    'defaultQuantity': defaultQuantity,
    'calories': calories,
    'proteinGrams': proteinGrams,
    'carbsGrams': carbsGrams,
    'fatGrams': fatGrams,
    'isCustom': isCustom,
  };

  factory IngredientItem.fromJson(Map<String, dynamic> json) => IngredientItem(
    name: (json['name'] as String?) ?? '',
    category: (json['category'] as String?) ?? 'Outros',
    defaultUnit: (json['defaultUnit'] as String?) ?? 'g',
    defaultQuantity: (json['defaultQuantity'] as num?)?.toDouble() ?? 100,
    calories: (json['calories'] as num?)?.toDouble(),
    proteinGrams: (json['proteinGrams'] as num?)?.toDouble(),
    carbsGrams: (json['carbsGrams'] as num?)?.toDouble(),
    fatGrams: (json['fatGrams'] as num?)?.toDouble(),
    isCustom: (json['isCustom'] as bool?) ?? false,
  );
}

const List<IngredientItem> standardIngredientStaples = [
  IngredientItem(
    name: 'Arroz cozido',
    category: 'Grãos e massas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 130,
    proteinGrams: 2.5,
    carbsGrams: 28.0,
    fatGrams: 0.3,
  ),
  IngredientItem(
    name: 'Feijão cozido',
    category: 'Grãos e massas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 76,
    proteinGrams: 4.8,
    carbsGrams: 13.6,
    fatGrams: 0.5,
  ),
  IngredientItem(
    name: 'Filé de peito de frango cru',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 120,
    proteinGrams: 23.0,
    carbsGrams: 0.0,
    fatGrams: 2.5,
  ),
  IngredientItem(
    name: 'Filé de frango grelhado',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 165,
    proteinGrams: 31.0,
    carbsGrams: 0.0,
    fatGrams: 3.6,
  ),
  IngredientItem(
    name: 'Carne moída (patinho)',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 133,
    proteinGrams: 21.7,
    carbsGrams: 0.0,
    fatGrams: 4.6,
  ),
  IngredientItem(
    name: 'Ovo de galinha cozido',
    category: 'Frango e proteínas',
    defaultUnit: 'un',
    defaultQuantity: 1,
    calories: 72,
    proteinGrams: 6.3,
    carbsGrams: 0.4,
    fatGrams: 4.8,
  ),
  IngredientItem(
    name: 'Batata doce cozida',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 77,
    proteinGrams: 0.6,
    carbsGrams: 18.4,
    fatGrams: 0.1,
  ),
  IngredientItem(
    name: 'Batata inglesa cozida',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 52,
    proteinGrams: 1.2,
    carbsGrams: 11.9,
    fatGrams: 0.1,
  ),
  IngredientItem(
    name: 'Aveia em flocos',
    category: 'Grãos e massas',
    defaultUnit: 'g',
    defaultQuantity: 30,
    calories: 118,
    proteinGrams: 4.3,
    carbsGrams: 20.0,
    fatGrams: 2.2,
  ),
  IngredientItem(
    name: 'Macarrão cozido',
    category: 'Grãos e massas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 158,
    proteinGrams: 5.8,
    carbsGrams: 31.0,
    fatGrams: 0.9,
  ),
  IngredientItem(
    name: 'Banana prata',
    category: 'Hortifruti',
    defaultUnit: 'un',
    defaultQuantity: 1,
    calories: 68,
    proteinGrams: 0.9,
    carbsGrams: 18.2,
    fatGrams: 0.1,
  ),
  IngredientItem(
    name: 'Cenoura',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 34,
    proteinGrams: 1.3,
    carbsGrams: 7.7,
    fatGrams: 0.2,
  ),
  IngredientItem(
    name: 'Cebola',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 50,
    calories: 19,
    proteinGrams: 0.5,
    carbsGrams: 4.4,
    fatGrams: 0.1,
  ),
  IngredientItem(
    name: 'Alho',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 5,
    calories: 7,
    proteinGrams: 0.3,
    carbsGrams: 1.6,
    fatGrams: 0.0,
  ),
  IngredientItem(
    name: 'Abóbora',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 26,
    proteinGrams: 1.0,
    carbsGrams: 6.5,
    fatGrams: 0.1,
  ),
  IngredientItem(
    name: 'Azeite de oliva',
    category: 'Outros itens',
    defaultUnit: 'ml',
    defaultQuantity: 13,
    calories: 108,
    proteinGrams: 0.0,
    carbsGrams: 0.0,
    fatGrams: 12.0,
  ),
  IngredientItem(
    name: 'Whey protein',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 30,
    calories: 120,
    proteinGrams: 24.0,
    carbsGrams: 2.0,
    fatGrams: 1.5,
  ),
  IngredientItem(
    name: 'Arroz cru',
    category: 'Grãos e massas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 360,
    proteinGrams: 7.0,
    carbsGrams: 79.0,
    fatGrams: 0.7,
  ),
  IngredientItem(
    name: 'Feijão cru',
    category: 'Grãos e massas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 330,
    proteinGrams: 20.0,
    carbsGrams: 60.0,
    fatGrams: 1.3,
  ),
  IngredientItem(
    name: 'Macarrão cru',
    category: 'Grãos e massas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 360,
    proteinGrams: 12.0,
    carbsGrams: 73.0,
    fatGrams: 1.5,
  ),
  IngredientItem(
    name: 'Mandioca cozida',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 125,
    proteinGrams: 0.6,
    carbsGrams: 30.0,
    fatGrams: 0.3,
  ),
  IngredientItem(
    name: 'Mandioca crua',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 151,
    proteinGrams: 1.1,
    carbsGrams: 36.0,
    fatGrams: 0.3,
  ),
  IngredientItem(
    name: 'Tomate',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 18,
    proteinGrams: 0.9,
    carbsGrams: 3.9,
    fatGrams: 0.2,
  ),
  IngredientItem(
    name: 'Repolho',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 25,
    proteinGrams: 1.3,
    carbsGrams: 5.8,
    fatGrams: 0.1,
  ),
  IngredientItem(
    name: 'Sobrecoxa de frango sem pele',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 160,
    proteinGrams: 20.0,
    carbsGrams: 0.0,
    fatGrams: 9.0,
  ),
  IngredientItem(
    name: 'Coxa de frango',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 120,
    proteinGrams: 18.0,
    carbsGrams: 0.0,
    fatGrams: 5.0,
  ),
  IngredientItem(
    name: 'Frango desfiado cozido',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 165,
    proteinGrams: 31.0,
    carbsGrams: 0.0,
    fatGrams: 3.6,
  ),
  IngredientItem(
    name: 'Tilápia / Peixe branco',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 96,
    proteinGrams: 20.0,
    carbsGrams: 0.0,
    fatGrams: 1.7,
  ),
  IngredientItem(
    name: 'Atum em lata',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 120,
    calories: 130,
    proteinGrams: 29.0,
    carbsGrams: 0.0,
    fatGrams: 1.0,
  ),
  IngredientItem(
    name: 'Pão de forma integral',
    category: 'Grãos e massas',
    defaultUnit: 'g',
    defaultQuantity: 50,
    calories: 120,
    proteinGrams: 5.0,
    carbsGrams: 22.0,
    fatGrams: 1.8,
  ),
  IngredientItem(
    name: 'Pão francês',
    category: 'Grãos e massas',
    defaultUnit: 'un',
    defaultQuantity: 1,
    calories: 135,
    proteinGrams: 4.5,
    carbsGrams: 28.0,
    fatGrams: 1.5,
  ),
  IngredientItem(
    name: 'Queijo muçarela',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 30,
    calories: 85,
    proteinGrams: 6.6,
    carbsGrams: 0.9,
    fatGrams: 6.3,
  ),
  IngredientItem(
    name: 'Queijo cottage',
    category: 'Frango e proteínas',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 98,
    proteinGrams: 11.0,
    carbsGrams: 3.4,
    fatGrams: 4.3,
  ),
  IngredientItem(
    name: 'Leite desnatado',
    category: 'Outros itens',
    defaultUnit: 'ml',
    defaultQuantity: 200,
    calories: 70,
    proteinGrams: 6.6,
    carbsGrams: 10.0,
    fatGrams: 0.2,
  ),
  IngredientItem(
    name: 'Leite integral',
    category: 'Outros itens',
    defaultUnit: 'ml',
    defaultQuantity: 200,
    calories: 120,
    proteinGrams: 6.4,
    carbsGrams: 9.6,
    fatGrams: 6.4,
  ),
  IngredientItem(
    name: 'Iogurte natural',
    category: 'Outros itens',
    defaultUnit: 'g',
    defaultQuantity: 170,
    calories: 90,
    proteinGrams: 7.0,
    carbsGrams: 8.0,
    fatGrams: 3.5,
  ),
  IngredientItem(
    name: 'Maçã',
    category: 'Hortifruti',
    defaultUnit: 'un',
    defaultQuantity: 1,
    calories: 72,
    proteinGrams: 0.4,
    carbsGrams: 19.0,
    fatGrams: 0.2,
  ),
  IngredientItem(
    name: 'Brócolis cozido',
    category: 'Hortifruti',
    defaultUnit: 'g',
    defaultQuantity: 100,
    calories: 35,
    proteinGrams: 2.4,
    carbsGrams: 7.2,
    fatGrams: 0.4,
  ),
];
