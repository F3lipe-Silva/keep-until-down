import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/services/normalized_data_projector.dart';

void main() {
  test('projects each domain into stable, unique entity keys', () {
    final data = <String, dynamic>{
      'profile': {'name': 'Felipe', 'selectedTitle': null},
      'goal': {'weeklyGoalKm': 30.0, 'weeklyTrainingDays': 5},
      'quickActivityShortcuts': ['run', 'walk', 'treadmill'],
      'weeklyRoutine': [
        {'dayIndex': 0, 'title': 'Descanso', 'type': 'rest'},
        {'dayIndex': 6, 'title': 'Sábado', 'type': 'cardio'},
      ],
      'shoes': [
        {'id': 'shoe-1', 'brand': 'Nike', 'name': 'Pegasus'},
      ],
      'workouts': [
        {
          'title': 'Corrida leve',
          'date': '2026-10-31T07:00:00.000',
          'totalSeconds': 1800,
        },
      ],
      'customWorkouts': [
        {'title': 'Meu plano', 'modality': 'run', 'intervals': []},
      ],
      'gym': {
        'exerciseCatalogVersion': 3,
        'sheets': [
          {'id': 'sheet-1', 'name': 'Treino A', 'exercises': []},
        ],
        'customExercises': [
          {'id': 'exercise-1', 'name': 'Remada'},
        ],
        'history': [
          {
            'sheetId': 'sheet-1',
            'sheetName': 'Treino A',
            'completedAt': '2026-10-31T08:00:00.000',
            'durationSeconds': 2400,
            'exercises': [],
          },
        ],
      },
      'nutrition': {
        'profile': {'name': 'Felipe'},
        'measurements': [
          {'day': '2026-10-31', 'weightKg': 80.0},
        ],
        'waterByDay': {'2026-10-31': 2000},
        'recipes': [
          {'id': 'recipe-1', 'name': 'Frango'},
        ],
        'hiddenDefaultRecipeIds': ['recipe-hidden'],
        'plannedMeals': [
          {
            'day': '2026-10-31',
            'slot': 'lunch',
            'recipeId': 'recipe-1',
            'portions': 1,
            'note': '',
          },
        ],
        'checkedShoppingItems': {
          '2026-10-26': ['frango'],
        },
        'ingredientPrices': {'frango': 20.0},
        'customIngredients': [
          {'name': 'Tempero caseiro'},
        ],
      },
    };

    final first = buildProjectedEntities(data);
    final second = buildProjectedEntities(data);

    expect(first, isNotEmpty);
    expect(
      first.map((item) => '${item.type}|${item.key}').toSet().length,
      first.length,
      reason: 'entity keys must be unique inside each type',
    );
    expect(
      first.map((item) => '${item.type}|${item.key}').toList(),
      second.map((item) => '${item.type}|${item.key}').toList(),
    );

    final types = first.map((item) => item.type).toSet();
    expect(
      types,
      containsAll(<String>[
        'profile',
        'goal',
        'quick_activity_shortcuts',
        'weekly_routine_day',
        'shoe',
        'workout',
        'custom_workout',
        'gym_sheet',
        'gym_custom_exercise',
        'gym_history',
        'nutrition_profile',
        'body_measurement',
        'water_day',
        'recipe',
        'planned_meal',
        'shopping_checked',
        'custom_ingredient',
      ]),
    );

    final merged = mergeProjectedEntities({}, first);
    expect((merged['profile'] as Map)['name'], 'Felipe');
    expect((merged['goal'] as Map)['weeklyTrainingDays'], 5);
    expect(merged['weeklyRoutine'], hasLength(2));
    expect(merged['workouts'], hasLength(1));
    expect(merged['shoes'], hasLength(1));
    expect(merged['customWorkouts'], hasLength(1));
    expect((merged['gym'] as Map)['sheets'], hasLength(1));
    expect((merged['gym'] as Map)['history'], hasLength(1));
    expect((merged['nutrition'] as Map)['recipes'], hasLength(1));
    expect((merged['nutrition'] as Map)['plannedMeals'], hasLength(1));
    expect((merged['nutrition'] as Map)['measurements'], hasLength(1));
    expect((merged['nutrition'] as Map)['waterByDay'], contains('2026-10-31'));
    expect(
      (merged['nutrition'] as Map)['checkedShoppingItems'],
      contains('2026-10-26'),
    );
    expect((merged['nutrition'] as Map)['customIngredients'], hasLength(1));

    final workout = first.firstWhere((item) => item.type == 'workout');
    final deleted = mergeProjectedEntities(merged, [
      ProjectedEntity(
        type: workout.type,
        key: workout.key,
        payload: const <String, dynamic>{},
        deleted: true,
      ),
    ]);
    expect(deleted['workouts'], isEmpty);
  });

  test('goal merge preserves settings that are local-only', () {
    final merged = mergeProjectedEntities(
      {
        'goal': {
          'weeklyGoalKm': 20.0,
          'weeklyTrainingDays': 3,
          'isDistanceGoalEnabled': true,
          'selectedPlanTitle': 'Plano 5K',
        },
      },
      [
        ProjectedEntity(
          type: 'goal',
          key: 'goal',
          payload: {'weeklyGoalKm': 20.0, 'weeklyTrainingDays': 5},
        ),
      ],
    );

    final goal = merged['goal'] as Map;
    expect(goal['weeklyTrainingDays'], 5);
    expect(goal['isDistanceGoalEnabled'], isTrue);
    expect(goal['selectedPlanTitle'], 'Plano 5K');
  });
}
