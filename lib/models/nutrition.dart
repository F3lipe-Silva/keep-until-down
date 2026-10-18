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
