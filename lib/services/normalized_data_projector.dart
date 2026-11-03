import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter/foundation.dart';

import 'app_data_service.dart';
import 'appwrite_service.dart';
import 'auth_service.dart';
import 'local_storage_service.dart';

/// One logical record extracted from the local JSON snapshot.
///
/// The normalized projection is intentionally record-oriented: a workout, a
/// gym sheet, a recipe or a routine day is its own row in Appwrite instead of
/// being buried inside one giant JSON document. The snapshot remains the local
/// source of truth while this projection prepares the database for incremental
/// synchronization and server-side queries.
@visibleForTesting
class ProjectedEntity {
  const ProjectedEntity({
    required this.type,
    required this.key,
    required this.payload,
    this.deleted = false,
  });

  final String type;
  final String key;
  final Object? payload;
  final bool deleted;
}

@visibleForTesting
List<ProjectedEntity> buildProjectedEntities(Map<String, dynamic> data) {
  final entities = <ProjectedEntity>[];

  void add(String type, String key, Object? payload, {String? rawKey}) {
    if (payload == null) return;
    if (payload is! Map && payload is! List) return;
    final candidate = _uniqueKey(entities, type, _safeKey(rawKey ?? key));
    entities.add(ProjectedEntity(type: type, key: candidate, payload: payload));
  }

  add('profile', 'profile', data['profile']);
  final goal = data['goal'];
  if (goal is Map) {
    add('goal', 'goal', {
      'weeklyGoalKm': (goal['weeklyGoalKm'] as num?)?.toDouble() ?? 0.0,
      'weeklyTrainingDays': (goal['weeklyTrainingDays'] as num?)?.toInt() ?? 4,
    });
  }
  add('quick_activity_shortcuts', 'shortcuts', data['quickActivityShortcuts']);

  final routine = data['weeklyRoutine'];
  if (routine is List) {
    for (final item in routine) {
      if (item is! Map) continue;
      final day = Map<String, dynamic>.from(item);
      add('weekly_routine_day', weeklyRoutineDayEntityKey(day), day);
    }
  }

  final shoes = data['shoes'];
  if (shoes is List) {
    for (final item in shoes) {
      if (item is! Map) continue;
      final shoe = Map<String, dynamic>.from(item);
      add('shoe', shoeEntityKey(shoe), shoe);
    }
  }

  final workouts = data['workouts'];
  if (workouts is List) {
    for (final item in workouts) {
      if (item is! Map) continue;
      final workout = Map<String, dynamic>.from(item);
      add('workout', workoutEntityKey(workout), workout);
    }
  }

  final customWorkouts = data['customWorkouts'];
  if (customWorkouts is List) {
    for (final item in customWorkouts) {
      if (item is! Map) continue;
      final workout = Map<String, dynamic>.from(item);
      add('custom_workout', customWorkoutEntityKey(workout), workout);
    }
  }

  final gym = data['gym'];
  if (gym is Map) {
    final gymMap = Map<String, dynamic>.from(gym);
    final sheets = gymMap['sheets'];
    if (sheets is List) {
      for (final item in sheets) {
        if (item is! Map) continue;
        final sheet = Map<String, dynamic>.from(item);
        add('gym_sheet', gymSheetEntityKey(sheet), sheet);
      }
    }
    final customExercises = gymMap['customExercises'];
    if (customExercises is List) {
      for (final item in customExercises) {
        if (item is! Map) continue;
        final exercise = Map<String, dynamic>.from(item);
        add(
          'gym_custom_exercise',
          gymCustomExerciseEntityKey(exercise),
          exercise,
        );
      }
    }
    final history = gymMap['history'];
    if (history is List) {
      for (final item in history) {
        if (item is! Map) continue;
        final session = Map<String, dynamic>.from(item);
        add('gym_history', gymHistoryEntityKey(session), session);
      }
    }
    add('gym_meta', 'gym_meta', {
      'exerciseCatalogVersion': gymMap['exerciseCatalogVersion'],
    });
  }

  final nutrition = data['nutrition'];
  if (nutrition is Map) {
    final nutritionMap = Map<String, dynamic>.from(nutrition);
    add('nutrition_profile', 'nutrition_profile', nutritionMap['profile']);

    final measurements = nutritionMap['measurements'];
    if (measurements is List) {
      for (final item in measurements) {
        if (item is! Map) continue;
        final measurement = Map<String, dynamic>.from(item);
        add('body_measurement', measurementEntityKey(measurement), measurement);
      }
    }

    final waterByDay = nutritionMap['waterByDay'];
    if (waterByDay is Map) {
      for (final entry in waterByDay.entries) {
        add('water_day', 'water_${entry.key}', {
          'day': entry.key,
          'milliliters': entry.value,
        });
      }
    }

    final recipes = nutritionMap['recipes'];
    if (recipes is List) {
      for (final item in recipes) {
        if (item is! Map) continue;
        final recipe = Map<String, dynamic>.from(item);
        add('recipe', recipeEntityKey(recipe), recipe);
      }
    }

    add(
      'nutrition_hidden_recipes',
      'hidden_recipes',
      nutritionMap['hiddenDefaultRecipeIds'],
    );

    final plannedMeals = nutritionMap['plannedMeals'];
    if (plannedMeals is List) {
      for (final item in plannedMeals) {
        if (item is! Map) continue;
        final meal = Map<String, dynamic>.from(item);
        add('planned_meal', plannedMealEntityKey(meal), meal);
      }
    }

    final checkedShopping = nutritionMap['checkedShoppingItems'];
    if (checkedShopping is Map) {
      for (final entry in checkedShopping.entries) {
        add('shopping_checked', 'shopping_${entry.key}', {
          'week': entry.key,
          'items': entry.value,
        });
      }
    }

    add(
      'nutrition_prices',
      'ingredient_prices',
      nutritionMap['ingredientPrices'],
    );

    final customIngredients = nutritionMap['customIngredients'];
    if (customIngredients is List) {
      for (final item in customIngredients) {
        if (item is! Map) continue;
        final ingredient = Map<String, dynamic>.from(item);
        add(
          'custom_ingredient',
          customIngredientEntityKey(ingredient),
          ingredient,
        );
      }
    }
  }

  return entities;
}

String workoutEntityKey(Map<String, dynamic> item) =>
    'workout_${_stableKey('${item['date']}|${item['title']}|${item['totalSeconds']}')}';

String weeklyRoutineDayEntityKey(Map<String, dynamic> item) =>
    'day_${item['dayIndex'] ?? item['day']}';

String shoeEntityKey(Map<String, dynamic> item) =>
    'shoe_${item['id'] ?? _stableKey(jsonEncode(item))}';

String gymSheetEntityKey(Map<String, dynamic> item) =>
    'gym_sheet_${item['id'] ?? _stableKey(jsonEncode(item))}';

String gymCustomExerciseEntityKey(Map<String, dynamic> item) =>
    'gym_exercise_${item['id'] ?? _stableKey(jsonEncode(item))}';

String recipeEntityKey(Map<String, dynamic> item) =>
    'recipe_${item['id'] ?? _stableKey(jsonEncode(item))}';

String measurementEntityKey(Map<String, dynamic> item) =>
    'measurement_${item['day'] ?? _stableKey(jsonEncode(item))}';

String plannedMealEntityKey(Map<String, dynamic> item) =>
    'meal_${item['day']}_${item['slot']}';

String customIngredientEntityKey(Map<String, dynamic> item) =>
    'ingredient_${item['name'] ?? _stableKey(jsonEncode(item))}';

String customWorkoutEntityKey(Map<String, dynamic> item) =>
    'custom_plan_${_stableKey('${item['title']}')}';

String gymHistoryEntityKey(Map<String, dynamic> item) =>
    'gym_session_${_stableKey('${item['sheetId']}|${item['completedAt']}|${item['durationSeconds']}')}';

/// Applies remote entities to a local data map. Used by the incremental sync
/// to merge each record independently. The input map is not mutated.
@visibleForTesting
Map<String, dynamic> mergeProjectedEntities(
  Map<String, dynamic> base,
  Iterable<ProjectedEntity> entities,
) {
  final data = Map<String, dynamic>.from(jsonDecode(jsonEncode(base)) as Map);
  for (final entity in entities) {
    _applyProjectedEntity(data, entity);
  }
  _sortProjectedData(data);
  return data;
}

void _applyProjectedEntity(Map<String, dynamic> data, ProjectedEntity entity) {
  final payload = entity.payload;
  final isMap = payload is Map;
  final mapPayload = isMap
      ? Map<String, dynamic>.from(payload)
      : <String, dynamic>{};

  switch (entity.type) {
    case 'profile':
      _setTopLevel(data, 'profile', mapPayload, entity.deleted);
      break;
    case 'goal':
      if (entity.deleted) {
        data.remove('goal');
      } else {
        final current = data['goal'];
        final merged = current is Map
            ? Map<String, dynamic>.from(current)
            : <String, dynamic>{};
        merged.addAll(mapPayload);
        data['goal'] = merged;
      }
      break;
    case 'quick_activity_shortcuts':
      if (entity.deleted) {
        data.remove('quickActivityShortcuts');
      } else if (payload is List) {
        data['quickActivityShortcuts'] = List<dynamic>.from(payload);
      }
      break;
    case 'weekly_routine_day':
      _applyTopLevelList(
        data,
        'weeklyRoutine',
        mapPayload,
        entity.deleted,
        (item) => weeklyRoutineDayEntityKey(item) == entity.key,
      );
      break;
    case 'shoe':
      _applyTopLevelList(
        data,
        'shoes',
        mapPayload,
        entity.deleted,
        (item) => shoeEntityKey(item) == entity.key,
      );
      break;
    case 'workout':
      _applyTopLevelList(
        data,
        'workouts',
        mapPayload,
        entity.deleted,
        (item) => workoutEntityKey(item) == entity.key,
      );
      break;
    case 'custom_workout':
      _applyTopLevelList(
        data,
        'customWorkouts',
        mapPayload,
        entity.deleted,
        (item) => customWorkoutEntityKey(item) == entity.key,
      );
      break;
    case 'gym_sheet':
      _applyNestedList(
        data,
        'gym',
        'sheets',
        mapPayload,
        entity.deleted,
        (item) =>
            gymSheetEntityKey(item) == entity.key ||
            item['id'] == entity.key ||
            'gym_sheet_${item['id']}' == entity.key,
      );
      break;
    case 'gym_custom_exercise':
      _applyNestedList(
        data,
        'gym',
        'customExercises',
        mapPayload,
        entity.deleted,
        (item) =>
            gymCustomExerciseEntityKey(item) == entity.key ||
            item['id'] == entity.key ||
            'gym_exercise_${item['id']}' == entity.key,
      );
      break;
    case 'gym_history':
      _applyNestedList(
        data,
        'gym',
        'history',
        mapPayload,
        entity.deleted,
        (item) => gymHistoryEntityKey(item) == entity.key,
      );
      break;
    case 'gym_meta':
      final gym = _ensureMap(data, 'gym');
      if (entity.deleted) {
        gym.remove('exerciseCatalogVersion');
      } else if (mapPayload['exerciseCatalogVersion'] != null) {
        gym['exerciseCatalogVersion'] = mapPayload['exerciseCatalogVersion'];
      }
      break;
    case 'nutrition_profile':
      final nutrition = _ensureMap(data, 'nutrition');
      if (entity.deleted) {
        nutrition.remove('profile');
      } else {
        nutrition['profile'] = mapPayload;
      }
      break;
    case 'body_measurement':
      _applyNestedList(
        data,
        'nutrition',
        'measurements',
        mapPayload,
        entity.deleted,
        (item) => measurementEntityKey(item) == entity.key,
      );
      break;
    case 'water_day':
      final nutrition = _ensureMap(data, 'nutrition');
      final water = _ensureMap(nutrition, 'waterByDay');
      final day = mapPayload['day'] ?? _keySuffix(entity.key, 'water_');
      if (entity.deleted) {
        water.remove(day);
      } else {
        water[day] = mapPayload['milliliters'];
      }
      break;
    case 'recipe':
      _applyNestedList(
        data,
        'nutrition',
        'recipes',
        mapPayload,
        entity.deleted,
        (item) => recipeEntityKey(item) == entity.key,
      );
      break;
    case 'nutrition_hidden_recipes':
      final nutrition = _ensureMap(data, 'nutrition');
      if (entity.deleted) {
        nutrition.remove('hiddenDefaultRecipeIds');
      } else if (payload is List) {
        nutrition['hiddenDefaultRecipeIds'] = List<dynamic>.from(payload);
      }
      break;
    case 'planned_meal':
      _applyNestedList(
        data,
        'nutrition',
        'plannedMeals',
        mapPayload,
        entity.deleted,
        (item) => plannedMealEntityKey(item) == entity.key,
      );
      break;
    case 'shopping_checked':
      final nutrition = _ensureMap(data, 'nutrition');
      final checked = _ensureMap(nutrition, 'checkedShoppingItems');
      final week = mapPayload['week'] ?? _keySuffix(entity.key, 'shopping_');
      if (entity.deleted) {
        checked.remove(week);
      } else if (mapPayload['items'] is List) {
        checked[week] = List<dynamic>.from(mapPayload['items'] as List);
      }
      break;
    case 'nutrition_prices':
      final nutrition = _ensureMap(data, 'nutrition');
      if (entity.deleted) {
        nutrition.remove('ingredientPrices');
      } else if (payload is Map) {
        nutrition['ingredientPrices'] = mapPayload;
      }
      break;
    case 'custom_ingredient':
      _applyNestedList(
        data,
        'nutrition',
        'customIngredients',
        mapPayload,
        entity.deleted,
        (item) => customIngredientEntityKey(item) == entity.key,
      );
      break;
  }
}

String _keySuffix(String key, String prefix) {
  return key.startsWith(prefix) ? key.substring(prefix.length) : key;
}

void _setTopLevel(
  Map<String, dynamic> data,
  String key,
  Map<String, dynamic> payload,
  bool deleted,
) {
  if (deleted) {
    data.remove(key);
  } else {
    data[key] = payload;
  }
}

void _applyTopLevelList(
  Map<String, dynamic> data,
  String key,
  Map<String, dynamic> payload,
  bool deleted,
  bool Function(Map<String, dynamic> item) matches,
) {
  final list = _ensureList(data, key);
  if (deleted) {
    list.removeWhere(
      (item) => item is Map && matches(Map<String, dynamic>.from(item)),
    );
    return;
  }
  final index = list.indexWhere(
    (item) => item is Map && matches(Map<String, dynamic>.from(item)),
  );
  if (index >= 0) {
    list[index] = payload;
    for (var i = list.length - 1; i > index; i--) {
      final item = list[i];
      if (item is Map && matches(Map<String, dynamic>.from(item))) {
        list.removeAt(i);
      }
    }
  } else {
    list.add(payload);
  }
}

void _applyNestedList(
  Map<String, dynamic> data,
  String parentKey,
  String listKey,
  Map<String, dynamic> payload,
  bool deleted,
  bool Function(Map<String, dynamic> item) matches,
) {
  final parent = _ensureMap(data, parentKey);
  final list = _ensureList(parent, listKey);
  if (deleted) {
    list.removeWhere(
      (item) => item is Map && matches(Map<String, dynamic>.from(item)),
    );
    return;
  }
  final index = list.indexWhere(
    (item) => item is Map && matches(Map<String, dynamic>.from(item)),
  );
  if (index >= 0) {
    list[index] = payload;
    for (var i = list.length - 1; i > index; i--) {
      final item = list[i];
      if (item is Map && matches(Map<String, dynamic>.from(item))) {
        list.removeAt(i);
      }
    }
  } else {
    list.add(payload);
  }
}

Map<String, dynamic> _ensureMap(Map<String, dynamic> parent, String key) {
  final value = parent[key];
  if (value is Map) {
    final map = Map<String, dynamic>.from(value);
    parent[key] = map;
    return map;
  }
  final map = <String, dynamic>{};
  parent[key] = map;
  return map;
}

List<dynamic> _ensureList(Map<String, dynamic> parent, String key) {
  final value = parent[key];
  if (value is List) return value;
  final list = <dynamic>[];
  parent[key] = list;
  return list;
}

void _sortProjectedData(Map<String, dynamic> data) {
  final workouts = data['workouts'];
  if (workouts is List) {
    workouts.sort((a, b) {
      if (a is! Map || b is! Map) return 0;
      return '${b['date']}'.compareTo('${a['date']}');
    });
  }
  final routine = data['weeklyRoutine'];
  if (routine is List) {
    routine.sort((a, b) {
      if (a is! Map || b is! Map) return 0;
      return (a['dayIndex'] as num? ?? 0).compareTo(b['dayIndex'] as num? ?? 0);
    });
  }
  final gym = data['gym'];
  if (gym is Map) {
    final history = gym['history'];
    if (history is List) {
      history.sort((a, b) {
        if (a is! Map || b is! Map) return 0;
        return '${b['completedAt']}'.compareTo('${a['completedAt']}');
      });
    }
  }
  final nutrition = data['nutrition'];
  if (nutrition is Map) {
    final measurements = nutrition['measurements'];
    if (measurements is List) {
      measurements.sort((a, b) {
        if (a is! Map || b is! Map) return 0;
        return '${b['day']}'.compareTo('${a['day']}');
      });
    }
    final recipes = nutrition['recipes'];
    if (recipes is List) {
      recipes.sort((a, b) {
        if (a is! Map || b is! Map) return 0;
        return '${a['name']}'.toLowerCase().compareTo(
          '${b['name']}'.toLowerCase(),
        );
      });
    }
  }
}

String _safeKey(String value) {
  final cleaned = value.replaceAll(RegExp(r'[^A-Za-z0-9_.:-]'), '_');
  return cleaned.length <= 240 ? cleaned : cleaned.substring(0, 240);
}

String _uniqueKey(List<ProjectedEntity> entities, String type, String key) {
  var candidate = key;
  var suffix = 2;
  while (entities.any(
    (entity) => entity.type == type && entity.key == candidate,
  )) {
    candidate = '${key}_$suffix';
    suffix++;
  }
  return candidate;
}

String _stableKey(String input) => _fnv1a64Hex(input);

int _fnv1a32(String input, int seed) {
  var hash = seed & 0xFFFFFFFF;
  for (final code in input.codeUnits) {
    hash ^= code;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash;
}

String _fnv1a64Hex(String input) {
  final first = _fnv1a32(input, 0x811c9dc5);
  final second = _fnv1a32(input, 0x01000193);
  return '${first.toRadixString(16).padLeft(8, '0')}'
      '${second.toRadixString(16).padLeft(8, '0')}';
}

/// Projects the current local snapshot into the `user_entities` table.
///
/// Uploads are incremental: an entity is only written again when its JSON hash
/// changes. Removed entities are marked with a tombstone so a future
/// incremental sync can propagate deletions safely.
class _RemoteEntity {
  const _RemoteEntity({
    required this.type,
    required this.key,
    required this.payload,
    required this.deleted,
    required this.hash,
  });

  final String type;
  final String key;
  final Object? payload;
  final bool deleted;
  final String hash;
}

class _RemoteTableMapping {
  const _RemoteTableMapping({
    required this.tableId,
    required this.rowId,
    required this.data,
  });

  final String tableId;
  final String rowId;
  final Map<String, dynamic> data;
}

/// Projects and synchronizes the local snapshot record by record across
/// dedicated, structured Appwrite tables.
///
/// Local JSON remains the offline source of truth. The sync compares the
/// current entity hash with the last synced index, uploads only changed
/// records and merges remote changes independently. When both sides changed
/// the same record, the current device wins; other records are unaffected.
class NormalizedDataProjector {
  NormalizedDataProjector._();

  static final NormalizedDataProjector _instance = NormalizedDataProjector._();

  factory NormalizedDataProjector() => _instance;

  static const List<String> _allTables = [
    'workouts',
    'gym_sheets',
    'gym_exercises',
    'gym_history',
    'nutrition_profile',
    'nutrition_meals',
    'nutrition_recipes',
    'nutrition_custom_items',
    'body_measurements',
    'shoes',
    'weekly_routine',
    'user_profile',
    'goals',
    'custom_plans',
    'user_settings',
  ];

  Future<bool>? _inFlight;

  /// Backwards-compatible helper for callers that only want the projection.
  Future<void> project() async {
    await sync();
  }

  Future<bool> sync() {
    final running = _inFlight;
    if (running != null) return running;

    late final Future<bool> future;
    future = _syncInternal().whenComplete(() {
      if (identical(_inFlight, future)) _inFlight = null;
    });
    _inFlight = future;
    return future;
  }

  Future<bool> _syncInternal() async {
    final auth = AuthService();
    final user = auth.user;
    if (user == null || auth.isOfflineSession) return true;

    final local = LocalStorageService();
    await local.initialize();
    final scope = local.activeScope;
    if (scope != 'user:${user.id}') return true;

    final localRevision = local.revision;
    final localData = local.exportActiveData();
    final localEntities = buildProjectedEntities(localData);
    final localIndex = local.syncEntityIndex;
    final remote = await _readRemoteEntities(user.id, scope);
    final newIndex = Map<String, String>.from(localIndex);
    final prefix = '$scope|';
    final permissions = [
      Permission.read(Role.user(user.id)),
      Permission.update(Role.user(user.id)),
      Permission.delete(Role.user(user.id)),
    ];
    final updatedAt = DateTime.now().toUtc().toIso8601String();
    final remoteChanges = <ProjectedEntity>[];
    final seen = <String>{};
    var didUpload = false;

    for (final entity in localEntities) {
      final indexKey = '$prefix${entity.type}|${entity.key}';
      if (!seen.add(indexKey)) continue;

      final payloadJson = jsonEncode(entity.payload);
      final hash = _fnv1a64Hex(payloadJson);
      final previous = localIndex[indexKey];
      final previousHash = _indexHash(previous);
      final remoteEntity = remote[indexKey];

      final localChanged =
          previous == null || previousHash != hash || remoteEntity == null;

      if (localChanged) {
        // Local data is authoritative for conflicts, so a fresh edit on this
        // device is never silently replaced by an older remote row.
        await _writeEntity(
          userId: user.id,
          entity: entity,
          deleted: false,
          permissions: permissions,
          updatedAt: updatedAt,
        );
        newIndex[indexKey] = hash;
        didUpload = true;
      } else if (remoteEntity.hash != previousHash) {
        remoteChanges.add(_toProjectedEntity(remoteEntity));
        newIndex[indexKey] = remoteEntity.deleted
            ? 'deleted'
            : remoteEntity.hash;
      }
    }

    // Local records that disappeared since the last sync become tombstones.
    for (final entry in localIndex.entries.toList()) {
      if (!entry.key.startsWith(prefix)) continue;
      if (seen.contains(entry.key)) continue;
      final previousHash = _indexHash(entry.value);
      if (previousHash == 'deleted') continue;

      final remoteEntity = remote[entry.key];
      if (remoteEntity != null && remoteEntity.deleted) {
        newIndex[entry.key] = 'deleted';
        continue;
      }

      final typeKey = entry.key.substring(prefix.length);
      final separator = typeKey.indexOf('|');
      final type = separator >= 0 ? typeKey.substring(0, separator) : typeKey;
      final key = separator >= 0 ? typeKey.substring(separator + 1) : '';
      await _writeEntity(
        userId: user.id,
        entity: ProjectedEntity(type: type, key: key, payload: const {}),
        deleted: true,
        permissions: permissions,
        updatedAt: updatedAt,
      );
      newIndex[entry.key] = 'deleted';
      didUpload = true;
    }

    // Records created or changed on another device and not present locally.
    for (final entry in remote.entries) {
      if (!entry.key.startsWith(prefix)) continue;
      if (seen.contains(entry.key)) continue;
      if (localIndex.containsKey(entry.key)) continue;

      if (entry.value.deleted) {
        newIndex[entry.key] = 'deleted';
        continue;
      }
      remoteChanges.add(_toProjectedEntity(entry.value));
      newIndex[entry.key] = entry.value.hash;
    }

    final merged = remoteChanges.isEmpty
        ? localData
        : mergeProjectedEntities(localData, remoteChanges);
    final needsWrite = didUpload || remoteChanges.isNotEmpty || local.isDirty;
    if (!needsWrite) return true;

    final applied = await local.replaceActiveDataIfUnchanged(
      merged,
      expectedScope: scope,
      expectedRevision: localRevision,
    );
    if (!applied) return false;

    await local.setSyncEntityIndex(newIndex);
    await AppDataService.reloadAll();
    return true;
  }

  Future<Map<String, _RemoteEntity>> _readRemoteEntities(
    String userId,
    String scope,
  ) async {
    final result = <String, _RemoteEntity>{};

    for (final tableId in _allTables) {
      var offset = 0;
      const limit = 100;
      while (true) {
        try {
          final page = await AppwriteService.tables.listRows(
            databaseId: AppwriteService.databaseId,
            tableId: tableId,
            queries: [
              Query.equal('userId', userId),
              Query.limit(limit),
              Query.offset(offset),
            ],
            total: false,
          );
          for (final row in page.rows) {
            final remoteEntity = _rowToRemoteEntity(tableId, row);
            if (remoteEntity != null) {
              result['$scope|${remoteEntity.type}|${remoteEntity.key}'] =
                  remoteEntity;
            }
          }
          if (page.rows.length < limit) break;
          offset += limit;
        } catch (_) {
          // If table query fails, skip gracefully
          break;
        }
      }
    }

    return result;
  }

  ProjectedEntity _toProjectedEntity(_RemoteEntity entity) {
    return ProjectedEntity(
      type: entity.type,
      key: entity.key,
      payload: entity.payload,
      deleted: entity.deleted,
    );
  }

  Future<void> _writeEntity({
    required String userId,
    required ProjectedEntity entity,
    required bool deleted,
    required List<String> permissions,
    required String updatedAt,
  }) async {
    final mapping = _entityToTableData(
      userId: userId,
      entity: entity,
      deleted: deleted,
      updatedAt: updatedAt,
    );
    await AppwriteService.tables.upsertRow(
      databaseId: AppwriteService.databaseId,
      tableId: mapping.tableId,
      rowId: mapping.rowId,
      permissions: permissions,
      data: mapping.data,
    );
  }

  String _indexHash(String? index) =>
      index == null ? '' : index.split(':').first;

  String _safeRowId(String key) {
    return 'r${_fnv1a64Hex(key)}';
  }

  _RemoteTableMapping _entityToTableData({
    required String userId,
    required ProjectedEntity entity,
    required bool deleted,
    required String updatedAt,
  }) {
    final payload = entity.payload;
    final map = payload is Map
        ? Map<String, dynamic>.from(payload)
        : <String, dynamic>{};
    final rowId = _safeRowId(entity.key);

    switch (entity.type) {
      case 'workout':
        return _RemoteTableMapping(
          tableId: 'workouts',
          rowId: rowId,
          data: {
            'userId': userId,
            'workoutId': entity.key,
            'title': map['title'] ?? '',
            'date': map['date'] ?? '',
            'totalSeconds': (map['totalSeconds'] as num?)?.toInt() ?? 0,
            if (map['distance'] != null)
              'distance': (map['distance'] as num).toDouble(),
            'modality': map['modality'] ?? 'run',
            if (map['planTitle'] != null) 'planTitle': map['planTitle'],
            'completedManually': map['completedManually'] == true,
            if (map['splits'] != null) 'splits': jsonEncode(map['splits']),
            if (map['path'] != null) 'path': jsonEncode(map['path']),
            if (map['gymExerciseNames'] != null)
              'gymExerciseNames': jsonEncode(map['gymExerciseNames']),
            if (map['gymExerciseDetails'] != null)
              'gymExerciseDetails': jsonEncode(map['gymExerciseDetails']),
            if (map['intervalsCompleted'] != null)
              'intervalsCompleted': (map['intervalsCompleted'] as num).toInt(),
            if (map['totalIntervals'] != null)
              'totalIntervals': (map['totalIntervals'] as num).toInt(),
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      case 'gym_sheet':
        final sheetId =
            map['id'] ??
            (entity.key.startsWith('gym_sheet_')
                ? entity.key.substring('gym_sheet_'.length)
                : entity.key);
        return _RemoteTableMapping(
          tableId: 'gym_sheets',
          rowId: rowId,
          data: {
            'userId': userId,
            'sheetId': sheetId,
            'name': map['name'] ?? '',
            'restBetweenSets': (map['restBetweenSets'] as num?)?.toInt() ?? 60,
            'restBetweenExercises':
                (map['restBetweenExercises'] as num?)?.toInt() ?? 120,
            if (map['lastCompleted'] != null)
              'lastCompleted': '${map['lastCompleted']}',
            'exercises': jsonEncode(map['exercises'] ?? []),
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      case 'gym_custom_exercise':
        final exerciseId =
            map['id'] ??
            (entity.key.startsWith('gym_exercise_')
                ? entity.key.substring('gym_exercise_'.length)
                : entity.key);
        return _RemoteTableMapping(
          tableId: 'gym_exercises',
          rowId: rowId,
          data: {
            'userId': userId,
            'exerciseId': exerciseId,
            'name': map['name'] ?? '',
            'muscleGroup': map['muscleGroup'] ?? '',
            if (map['description'] != null) 'description': map['description'],
            'type': map['type'] ?? 'gym',
            'difficulty': map['difficulty'] ?? 'Geral',
            'equipment': map['equipment'] ?? 'Nenhum',
            if (map['imageUrl'] != null) 'imageUrl': map['imageUrl'],
            'isCustom': map['isCustom'] ?? true,
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      case 'gym_history':
        return _RemoteTableMapping(
          tableId: 'gym_history',
          rowId: rowId,
          data: {
            'userId': userId,
            'sessionId': entity.key,
            if (map['sheetId'] != null) 'sheetId': map['sheetId'],
            'sheetName': map['sheetName'] ?? '',
            'date': map['completedAt'] ?? map['date'] ?? '',
            'durationSeconds': (map['durationSeconds'] as num?)?.toInt() ?? 0,
            'performedExercises': jsonEncode(map['exercises'] ?? []),
            if (map['notes'] != null) 'notes': map['notes'],
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      case 'nutrition_profile':
        return _RemoteTableMapping(
          tableId: 'nutrition_profile',
          rowId: _safeRowId('nutrition_profile'),
          data: {
            'userId': userId,
            if (map['weightKg'] != null)
              'weightKg': (map['weightKg'] as num).toDouble(),
            if (map['heightCm'] != null)
              'heightCm': (map['heightCm'] as num).toDouble(),
            if (map['age'] != null) 'age': (map['age'] as num).toInt(),
            if (map['gender'] != null) 'gender': map['gender'],
            if (map['activityLevel'] != null)
              'activityLevel': map['activityLevel'],
            if (map['goalType'] != null) 'goalType': map['goalType'],
            if (map['targetCalories'] != null)
              'targetCalories': (map['targetCalories'] as num).toDouble(),
            if (map['targetProtein'] != null)
              'targetProtein': (map['targetProtein'] as num).toDouble(),
            if (map['targetCarbs'] != null)
              'targetCarbs': (map['targetCarbs'] as num).toDouble(),
            if (map['targetFat'] != null)
              'targetFat': (map['targetFat'] as num).toDouble(),
            'updatedAt': updatedAt,
          },
        );

      case 'planned_meal':
        return _RemoteTableMapping(
          tableId: 'nutrition_meals',
          rowId: rowId,
          data: {
            'userId': userId,
            'mealKey': entity.key,
            'day': map['day'] ?? '',
            'slot': map['slot'] ?? '',
            'recipeId': map['recipeId'] ?? '',
            'portions': (map['portions'] as num?)?.toInt() ?? 1,
            if (map['note'] != null) 'note': map['note'],
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      case 'recipe':
        return _RemoteTableMapping(
          tableId: 'nutrition_recipes',
          rowId: rowId,
          data: {
            'userId': userId,
            'recipeId': map['id'] ?? entity.key,
            'name': map['name'] ?? '',
            if (map['instructions'] != null)
              'instructions': map['instructions'],
            'servings': (map['servings'] as num?)?.toInt() ?? 1,
            'preparationMinutes':
                (map['preparationMinutes'] as num?)?.toInt() ?? 0,
            if (map['calories'] != null)
              'calories': (map['calories'] as num).toDouble(),
            if (map['proteinGrams'] != null)
              'proteinGrams': (map['proteinGrams'] as num).toDouble(),
            if (map['carbsGrams'] != null)
              'carbsGrams': (map['carbsGrams'] as num).toDouble(),
            if (map['fatGrams'] != null)
              'fatGrams': (map['fatGrams'] as num).toDouble(),
            'ingredients': jsonEncode(map['ingredients'] ?? []),
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      case 'custom_ingredient':
        return _RemoteTableMapping(
          tableId: 'nutrition_custom_items',
          rowId: rowId,
          data: {
            'userId': userId,
            'itemKey': entity.key,
            'name': map['name'] ?? '',
            'category': map['category'] ?? 'Outros',
            'defaultUnit': map['defaultUnit'] ?? 'g',
            'defaultQuantity':
                (map['defaultQuantity'] as num?)?.toDouble() ?? 100.0,
            if (map['calories'] != null)
              'calories': (map['calories'] as num).toDouble(),
            if (map['proteinGrams'] != null)
              'proteinGrams': (map['proteinGrams'] as num).toDouble(),
            if (map['carbsGrams'] != null)
              'carbsGrams': (map['carbsGrams'] as num).toDouble(),
            if (map['fatGrams'] != null)
              'fatGrams': (map['fatGrams'] as num).toDouble(),
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      case 'body_measurement':
        return _RemoteTableMapping(
          tableId: 'body_measurements',
          rowId: rowId,
          data: {
            'userId': userId,
            'day': map['day'] ?? '',
            if (map['weightKg'] != null)
              'weightKg': (map['weightKg'] as num).toDouble(),
            if (map['bodyFat'] != null)
              'bodyFat': (map['bodyFat'] as num).toDouble(),
            if (map['chest'] != null) 'chest': (map['chest'] as num).toDouble(),
            if (map['waist'] != null) 'waist': (map['waist'] as num).toDouble(),
            if (map['arms'] != null) 'arms': (map['arms'] as num).toDouble(),
            if (map['calves'] != null)
              'calves': (map['calves'] as num).toDouble(),
            if (map['thighs'] != null)
              'thighs': (map['thighs'] as num).toDouble(),
            if (map['notes'] != null) 'notes': map['notes'],
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      case 'shoe':
        return _RemoteTableMapping(
          tableId: 'shoes',
          rowId: rowId,
          data: {
            'userId': userId,
            'shoeId': map['id'] ?? entity.key,
            'name': map['name'] ?? '',
            'brand': map['brand'] ?? '',
            'totalDistanceKm': (map['distanceKm'] as num?)?.toDouble() ?? 0.0,
            'maxDistanceKm':
                (map['maxDistanceKm'] as num?)?.toDouble() ?? 600.0,
            'isRetired': map['isRetired'] == true,
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      case 'weekly_routine_day':
        final title = map['title'] ?? map['focus'] ?? '';
        final isRest = map['isRestDay'] == true || map['type'] == 'rest';
        return _RemoteTableMapping(
          tableId: 'weekly_routine',
          rowId: rowId,
          data: {
            'userId': userId,
            'dayOfWeek': (map['dayIndex'] as num?)?.toInt() ?? 0,
            'focus': title.toString(),
            'isRestDay': isRest,
            if (map['planTitle'] != null)
              'planTitle': map['planTitle'].toString(),
            if (map['notes'] != null) 'notes': map['notes'].toString(),
            'payload': jsonEncode(map),
            'updatedAt': updatedAt,
          },
        );

      case 'profile':
        return _RemoteTableMapping(
          tableId: 'user_profile',
          rowId: _safeRowId('profile'),
          data: {
            'userId': userId,
            'name': map['name'] ?? '',
            if (map['bio'] != null) 'bio': map['bio'],
            'level': (map['level'] as num?)?.toInt() ?? 1,
            'xp': (map['xp'] as num?)?.toInt() ?? 0,
            if (map['avatarPath'] != null) 'avatarPath': map['avatarPath'],
            'updatedAt': updatedAt,
          },
        );

      case 'goal':
        return _RemoteTableMapping(
          tableId: 'goals',
          rowId: _safeRowId('goal'),
          data: {
            'userId': userId,
            'weeklyGoalKm': (map['weeklyGoalKm'] as num?)?.toDouble() ?? 0.0,
            'weeklyTrainingDays':
                (map['weeklyTrainingDays'] as num?)?.toInt() ?? 4,
            'updatedAt': updatedAt,
          },
        );

      case 'custom_workout':
        return _RemoteTableMapping(
          tableId: 'custom_plans',
          rowId: rowId,
          data: {
            'userId': userId,
            'planId': entity.key,
            'title': map['title'] ?? '',
            if (map['description'] != null) 'description': map['description'],
            if (map['level'] != null) 'level': map['level'],
            if (map['weeksCount'] != null)
              'weeksCount': (map['weeksCount'] as num).toInt(),
            'sessions': jsonEncode(map['sessions'] ?? []),
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );

      default:
        return _RemoteTableMapping(
          tableId: 'user_settings',
          rowId: rowId,
          data: {
            'userId': userId,
            'settingKey': '${entity.type}:${entity.key}',
            'payload': jsonEncode(entity.payload),
            'deleted': deleted,
            'updatedAt': updatedAt,
          },
        );
    }
  }

  _RemoteEntity? _rowToRemoteEntity(String tableId, Row row) {
    final d = row.data;
    final deleted = d['deleted'] == true;

    switch (tableId) {
      case 'workouts':
        final key = d['workoutId'] as String? ?? row.$id;
        final payload = {
          'title': d['title'],
          'date': d['date'],
          'totalSeconds': d['totalSeconds'],
          if (d['distance'] != null) 'distance': d['distance'],
          'modality': d['modality'] ?? 'run',
          if (d['planTitle'] != null) 'planTitle': d['planTitle'],
          'completedManually': d['completedManually'] == true,
          if (d['splits'] != null && '${d['splits']}'.isNotEmpty)
            'splits': jsonDecode(d['splits'] as String),
          if (d['path'] != null && '${d['path']}'.isNotEmpty)
            'path': jsonDecode(d['path'] as String),
          if (d['gymExerciseNames'] != null &&
              '${d['gymExerciseNames']}'.isNotEmpty)
            'gymExerciseNames': jsonDecode(d['gymExerciseNames'] as String),
          if (d['gymExerciseDetails'] != null &&
              '${d['gymExerciseDetails']}'.isNotEmpty)
            'gymExerciseDetails': jsonDecode(d['gymExerciseDetails'] as String),
          if (d['intervalsCompleted'] != null)
            'intervalsCompleted': d['intervalsCompleted'],
          if (d['totalIntervals'] != null)
            'totalIntervals': d['totalIntervals'],
        };
        return _RemoteEntity(
          type: 'workout',
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'gym_sheets':
        final rawSheetId = d['sheetId'] as String? ?? row.$id;
        final key = rawSheetId.startsWith('gym_sheet_')
            ? rawSheetId
            : 'gym_sheet_$rawSheetId';
        final payload = {
          'id':
              d['sheetId'] ??
              (key.startsWith('gym_sheet_')
                  ? key.substring('gym_sheet_'.length)
                  : key),
          'name': d['name'] ?? '',
          'restBetweenSets': d['restBetweenSets'] ?? 60,
          'restBetweenExercises': d['restBetweenExercises'] ?? 120,
          if (d['lastCompleted'] != null) 'lastCompleted': d['lastCompleted'],
          'exercises': jsonDecode(d['exercises'] as String? ?? '[]'),
        };
        return _RemoteEntity(
          type: 'gym_sheet',
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'gym_exercises':
        final rawExerciseId = d['exerciseId'] as String? ?? row.$id;
        final key = rawExerciseId.startsWith('gym_exercise_')
            ? rawExerciseId
            : 'gym_exercise_$rawExerciseId';
        final payload = {
          'id':
              d['exerciseId'] ??
              (key.startsWith('gym_exercise_')
                  ? key.substring('gym_exercise_'.length)
                  : key),
          'name': d['name'] ?? '',
          'muscleGroup': d['muscleGroup'] ?? '',
          if (d['description'] != null) 'description': d['description'],
          'type': d['type'] ?? 'gym',
          'difficulty': d['difficulty'] ?? 'Geral',
          'equipment': d['equipment'] ?? 'Nenhum',
          if (d['imageUrl'] != null) 'imageUrl': d['imageUrl'],
          'isCustom': d['isCustom'] ?? true,
        };
        return _RemoteEntity(
          type: 'gym_custom_exercise',
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'gym_history':
        final key = d['sessionId'] as String? ?? row.$id;
        final payload = {
          if (d['sheetId'] != null) 'sheetId': d['sheetId'],
          'sheetName': d['sheetName'],
          'completedAt': d['date'],
          'durationSeconds': d['durationSeconds'],
          'exercises': jsonDecode(d['performedExercises'] as String? ?? '[]'),
          if (d['notes'] != null) 'notes': d['notes'],
        };
        return _RemoteEntity(
          type: 'gym_history',
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'nutrition_profile':
        final payload = {
          if (d['weightKg'] != null) 'weightKg': d['weightKg'],
          if (d['heightCm'] != null) 'heightCm': d['heightCm'],
          if (d['age'] != null) 'age': d['age'],
          if (d['gender'] != null) 'gender': d['gender'],
          if (d['activityLevel'] != null) 'activityLevel': d['activityLevel'],
          if (d['goalType'] != null) 'goalType': d['goalType'],
          if (d['targetCalories'] != null)
            'targetCalories': d['targetCalories'],
          if (d['targetProtein'] != null) 'targetProtein': d['targetProtein'],
          if (d['targetCarbs'] != null) 'targetCarbs': d['targetCarbs'],
          if (d['targetFat'] != null) 'targetFat': d['targetFat'],
        };
        return _RemoteEntity(
          type: 'nutrition_profile',
          key: 'nutrition_profile',
          payload: payload,
          deleted: false,
          hash: _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'nutrition_meals':
        final key = d['mealKey'] as String? ?? row.$id;
        final payload = {
          'day': d['day'],
          'slot': d['slot'],
          'recipeId': d['recipeId'],
          'portions': d['portions'] ?? 1,
          if (d['note'] != null) 'note': d['note'],
        };
        return _RemoteEntity(
          type: 'planned_meal',
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'nutrition_recipes':
        final key = d['recipeId'] as String? ?? row.$id;
        final payload = {
          'id': d['recipeId'],
          'name': d['name'],
          if (d['instructions'] != null) 'instructions': d['instructions'],
          'servings': d['servings'] ?? 1,
          'preparationMinutes': d['preparationMinutes'] ?? 0,
          if (d['calories'] != null) 'calories': d['calories'],
          if (d['proteinGrams'] != null) 'proteinGrams': d['proteinGrams'],
          if (d['carbsGrams'] != null) 'carbsGrams': d['carbsGrams'],
          if (d['fatGrams'] != null) 'fatGrams': d['fatGrams'],
          'ingredients': jsonDecode(d['ingredients'] as String? ?? '[]'),
        };
        return _RemoteEntity(
          type: 'recipe',
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'nutrition_custom_items':
        final key = d['itemKey'] as String? ?? row.$id;
        final payload = {
          'name': d['name'],
          'category': d['category'] ?? 'Outros',
          'defaultUnit': d['defaultUnit'] ?? 'g',
          'defaultQuantity': d['defaultQuantity'] ?? 100.0,
          if (d['calories'] != null) 'calories': d['calories'],
          if (d['proteinGrams'] != null) 'proteinGrams': d['proteinGrams'],
          if (d['carbsGrams'] != null) 'carbsGrams': d['carbsGrams'],
          if (d['fatGrams'] != null) 'fatGrams': d['fatGrams'],
          'isCustom': true,
        };
        return _RemoteEntity(
          type: 'custom_ingredient',
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'body_measurements':
        final day = d['day'] as String? ?? '';
        final payload = {
          'day': day,
          if (d['weightKg'] != null) 'weightKg': d['weightKg'],
          if (d['bodyFat'] != null) 'bodyFat': d['bodyFat'],
          if (d['chest'] != null) 'chest': d['chest'],
          if (d['waist'] != null) 'waist': d['waist'],
          if (d['arms'] != null) 'arms': d['arms'],
          if (d['calves'] != null) 'calves': d['calves'],
          if (d['thighs'] != null) 'thighs': d['thighs'],
          if (d['notes'] != null) 'notes': d['notes'],
        };
        return _RemoteEntity(
          type: 'body_measurement',
          key: 'measurement_$day',
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'shoes':
        final key = d['shoeId'] as String? ?? row.$id;
        final payload = {
          'id': d['shoeId'],
          'name': d['name'],
          'brand': d['brand'],
          'distanceKm': d['totalDistanceKm'] ?? 0.0,
          'maxDistanceKm': d['maxDistanceKm'] ?? 600.0,
          'isRetired': d['isRetired'] == true,
        };
        return _RemoteEntity(
          type: 'shoe',
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'weekly_routine':
        final day = (d['dayOfWeek'] as num?)?.toInt() ?? 0;
        final rawPayload = d['payload'] as String?;
        Map<String, dynamic> payload = {};
        if (rawPayload != null && rawPayload.trim().isNotEmpty) {
          try {
            payload = Map<String, dynamic>.from(jsonDecode(rawPayload) as Map);
          } catch (_) {
            payload = {};
          }
        }
        if (payload.isEmpty) {
          final isRest = d['isRestDay'] == true;
          final title = (d['focus'] ?? d['title'] ?? 'Treino').toString();
          payload = {
            'dayIndex': day,
            'title': title.isNotEmpty
                ? title
                : (isRest ? 'Descanso' : 'Treino'),
            'type': isRest ? 'rest' : 'custom',
            'focus': title,
            'isRestDay': isRest,
            if (d['planTitle'] != null) 'planTitle': d['planTitle'],
            if (d['notes'] != null) 'notes': d['notes'],
          };
        }
        return _RemoteEntity(
          type: 'weekly_routine_day',
          key: 'day_$day',
          payload: payload,
          deleted: false,
          hash: _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'user_profile':
        final payload = {
          'name': d['name'],
          if (d['bio'] != null) 'bio': d['bio'],
          'level': d['level'] ?? 1,
          'xp': d['xp'] ?? 0,
          if (d['avatarPath'] != null) 'avatarPath': d['avatarPath'],
        };
        return _RemoteEntity(
          type: 'profile',
          key: 'profile',
          payload: payload,
          deleted: false,
          hash: _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'goals':
        final payload = {
          'weeklyGoalKm': d['weeklyGoalKm'] ?? 0.0,
          'weeklyTrainingDays': (d['weeklyTrainingDays'] as num?)?.toInt() ?? 4,
        };
        return _RemoteEntity(
          type: 'goal',
          key: 'goal',
          payload: payload,
          deleted: false,
          hash: _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'custom_plans':
        final key = d['planId'] as String? ?? row.$id;
        final payload = {
          'title': d['title'],
          if (d['description'] != null) 'description': d['description'],
          if (d['level'] != null) 'level': d['level'],
          if (d['weeksCount'] != null) 'weeksCount': d['weeksCount'],
          'sessions': jsonDecode(d['sessions'] as String? ?? '[]'),
        };
        return _RemoteEntity(
          type: 'custom_workout',
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted ? 'deleted' : _fnv1a64Hex(jsonEncode(payload)),
        );

      case 'user_settings':
        final settingKey = d['settingKey'] as String? ?? '';
        final colon = settingKey.indexOf(':');
        final type = colon >= 0 ? settingKey.substring(0, colon) : 'setting';
        final key = colon >= 0 ? settingKey.substring(colon + 1) : settingKey;
        final payload = jsonDecode(d['payload'] as String? ?? '{}');
        return _RemoteEntity(
          type: type,
          key: key,
          payload: payload,
          deleted: deleted,
          hash: deleted
              ? 'deleted'
              : _fnv1a64Hex(d['payload'] as String? ?? '{}'),
        );

      default:
        return null;
    }
  }
}
