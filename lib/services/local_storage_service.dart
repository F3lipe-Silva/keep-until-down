import 'dart:convert';
import 'dart:io';

import 'storage_persistence.dart';
import 'storage_persistence_io.dart'
    if (dart.library.html) 'storage_persistence_web.dart'
    as persistence;

class LocalStorageService {
  LocalStorageService._();

  static final LocalStorageService _instance = LocalStorageService._();

  factory LocalStorageService() => _instance;

  static const _guestScope = 'guest';

  StoragePersistence? _persistence;
  bool _initialized = false;
  Future<void> _writeQueue = Future.value();
  Map<String, dynamic> _root = _emptyRoot();

  /// Optional hook fired after a user-facing local change. The app uses it to
  /// debounce cloud synchronization without making storage depend on Appwrite.
  void Function()? onLocalWrite;

  static Map<String, dynamic> _emptyRoot() => {
    'version': 1,
    'activeScope': _guestScope,
    'cachedUser': null,
    'scopes': <String, dynamic>{
      _guestScope: <String, dynamic>{
        'dirty': false,
        'revision': 0,
        'data': <String, dynamic>{},
      },
    },
  };

  Future<void> initialize({
    Directory? directory,
    StoragePersistence? storage,
  }) async {
    if (_initialized) return;

    _persistence =
        storage ??
        await persistence.createStoragePersistence(
          directoryPath: directory?.path,
        );

    final stored = await _persistence!.read();
    if (stored != null) {
      if (!isValidStoragePayload(stored)) {
        throw const FormatException('Estrutura dos dados locais inválida.');
      }
      _root = Map<String, dynamic>.from(jsonDecode(stored) as Map);
    }

    _normalizeRoot();
    _initialized = true;
  }

  String get activeScope => (_root['activeScope'] as String?) ?? _guestScope;

  bool get isDirty => (_activeScopeMap['dirty'] as bool?) ?? false;

  int get revision => (_activeScopeMap['revision'] as int?) ?? 0;

  String? get syncGeneration => _activeScopeMap['syncGeneration'] as String?;

  Set<String> get dirtyKeys {
    final value = _activeScopeMap['dirtyKeys'];
    if (value is List) return value.whereType<String>().toSet();
    return const <String>{};
  }

  /// Local bookkeeping for the entity-level projection. Keys are prefixed by
  /// the account scope so two accounts never share an index entry.
  Map<String, String> get syncEntityIndex {
    final value = _root['syncEntityIndex'];
    if (value is Map) {
      return value.map((key, item) => MapEntry('$key', '$item'));
    }
    return <String, String>{};
  }

  Future<void> setSyncEntityIndex(Map<String, String> index) async {
    await initialize();
    _root['syncEntityIndex'] = Map<String, String>.from(index);
    await _persist();
  }

  Map<String, dynamic>? get cachedUser {
    final value = _root['cachedUser'];
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  dynamic read(String key) {
    final value = _activeData[key];
    return _deepCopy(value);
  }

  bool containsKey(String key) => _activeData.containsKey(key);

  Map<String, dynamic> exportActiveData() {
    return Map<String, dynamic>.from(_deepCopy(_activeData) as Map);
  }

  Future<void> write(String key, Object? value, {bool markDirty = true}) async {
    await initialize();
    final scope = _activeScopeMap;
    final data = _dataForScope(scope);
    data[key] = _deepCopy(value);
    scope['revision'] = ((scope['revision'] as int?) ?? 0) + 1;
    if (markDirty) {
      scope['dirty'] = true;
      final keys = _dirtyKeysForScope(scope)..add(key);
      scope['dirtyKeys'] = keys.toList()..sort();
    }
    await _persist();
    if (markDirty) onLocalWrite?.call();
  }

  Future<void> replaceActiveData(
    Map<String, dynamic> data, {
    bool markDirty = false,
  }) async {
    await initialize();
    _activeScopeMap['data'] = _deepCopy(data);
    _activeScopeMap['dirty'] = markDirty;
    _activeScopeMap['dirtyKeys'] = markDirty ? data.keys.toList() : <String>[];
    _activeScopeMap['revision'] = revision + 1;
    await _persist();
    if (markDirty) onLocalWrite?.call();
  }

  /// An upload can finish after another local edit. Keep the new remote base
  /// without marking those newer edits as synced.
  Future<void> recordSyncGeneration(String scope, String generation) async {
    await initialize();
    if (activeScope != scope) return;
    _activeScopeMap['syncGeneration'] = generation;
    await _persist();
  }

  Future<bool> replaceActiveDataIfUnchanged(
    Map<String, dynamic> data, {
    required String expectedScope,
    required int expectedRevision,
    String? syncGeneration,
  }) async {
    await initialize();
    if (activeScope != expectedScope || revision != expectedRevision) {
      return false;
    }

    _activeScopeMap['data'] = _deepCopy(data);
    _activeScopeMap['dirty'] = false;
    _activeScopeMap['dirtyKeys'] = <String>[];
    _activeScopeMap['syncGeneration'] = syncGeneration;
    await _persist();
    return true;
  }

  Future<void> markClean() async {
    await initialize();
    _activeScopeMap['dirty'] = false;
    _activeScopeMap['dirtyKeys'] = <String>[];
    await _persist();
  }

  Future<void> switchToGuest() async {
    await initialize();
    _ensureScope(_guestScope);
    _root['activeScope'] = _guestScope;
    await _persist();
  }

  Future<void> switchToUser(
    String userId, {
    String? previousScope,
    bool mergeDirtyGuest = true,
    bool mergeLocalData = false,
  }) async {
    await initialize();
    final scope = 'user:$userId';
    final fromScope = previousScope ?? activeScope;
    _ensureScope(scope);

    final userScope = _scopeMap(scope);
    final userData = _dataForScope(userScope);
    final userDirtyKeys = _dirtyKeysForScope(userScope);
    var modified = false;

    // 1. If guest has dirty edits, migrate them into the user scope once.
    if (mergeDirtyGuest) {
      final guest = _scopeMap(_guestScope);
      if ((guest['dirty'] as bool?) == true) {
        final guestData = _dataForScope(guest);
        final guestKeys = _dirtyKeysForScope(guest);
        final keysToMerge = guestKeys.isEmpty
            ? guestData.keys.toSet()
            : guestKeys;

        for (final key in keysToMerge) {
          if (guestData.containsKey(key)) {
            userData[key] = _deepCopy(guestData[key]);
          }
        }

        userDirtyKeys.addAll(keysToMerge);
        modified = keysToMerge.isNotEmpty;

        guest['dirty'] = false;
        guest['dirtyKeys'] = <String>[];
      }
    }

    // 2. If mergeLocalData is explicitly requested (e.g. on user login),
    // and the target user has no workouts/gym, merge from previous scope.
    if (mergeLocalData &&
        fromScope != scope &&
        _scopes.containsKey(fromScope) &&
        _hasNoGymOrWorkouts(userData)) {
      final prevScopeMap = _scopeMap(fromScope);
      final prevData = _dataForScope(prevScopeMap);
      final changedKeys = _mergeScopeData(prevData, userData);
      if (changedKeys.isNotEmpty) {
        userDirtyKeys.addAll(changedKeys);
        modified = true;
      }
    }

    if (modified) {
      userScope['dirty'] = true;
      userScope['dirtyKeys'] = userDirtyKeys.toList()..sort();
      userScope['revision'] = ((userScope['revision'] as int?) ?? 0) + 1;
    }

    _root['activeScope'] = scope;
    await _persist();
  }

  Future<void> setCachedUser(Map<String, dynamic> user) async {
    await initialize();
    _root['cachedUser'] = _deepCopy(user);
    await _persist();
  }

  Future<void> clearCachedUser() async {
    await initialize();
    _root['cachedUser'] = null;
    await _persist();
  }

  Map<String, dynamic> get _scopes {
    final value = _root['scopes'];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      final converted = Map<String, dynamic>.from(value);
      _root['scopes'] = converted;
      return converted;
    }
    final converted = <String, dynamic>{};
    _root['scopes'] = converted;
    return converted;
  }

  Map<String, dynamic> get _activeScopeMap => _scopeMap(activeScope);

  Map<String, dynamic> get _activeData {
    return _dataForScope(_activeScopeMap);
  }

  Map<String, dynamic> _dataForScope(Map<String, dynamic> scope) {
    final value = scope['data'];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      final converted = Map<String, dynamic>.from(value);
      scope['data'] = converted;
      return converted;
    }
    final converted = <String, dynamic>{};
    scope['data'] = converted;
    return converted;
  }

  Set<String> _dirtyKeysForScope(Map<String, dynamic> scope) {
    final value = scope['dirtyKeys'];
    if (value is List) return value.whereType<String>().toSet();
    return <String>{};
  }

  Map<String, dynamic> _scopeMap(String scope) {
    _ensureScope(scope);
    final value = _scopes[scope];
    if (value is Map<String, dynamic>) return value;
    final converted = Map<String, dynamic>.from(value as Map);
    _scopes[scope] = converted;
    return converted;
  }

  void _ensureScope(String scope) {
    final scopes = _scopes;
    if (scopes[scope] is! Map) {
      scopes[scope] = <String, dynamic>{
        'dirty': false,
        'revision': 0,
        'dirtyKeys': <String>[],
        'data': <String, dynamic>{},
      };
    } else {
      final existing = scopes[scope];
      final scopeMap = existing is Map<String, dynamic>
          ? existing
          : Map<String, dynamic>.from(existing as Map);
      scopeMap['dirty'] = (scopeMap['dirty'] as bool?) ?? false;
      scopeMap['revision'] = (scopeMap['revision'] as int?) ?? 0;
      scopeMap['dirtyKeys'] = scopeMap['dirtyKeys'] is List
          ? List<String>.from(
              (scopeMap['dirtyKeys'] as List).whereType<String>(),
            )
          : <String>[];
      scopeMap['data'] = scopeMap['data'] is Map
          ? Map<String, dynamic>.from(scopeMap['data'] as Map)
          : <String, dynamic>{};
      scopes[scope] = scopeMap;
    }
  }

  void _normalizeRoot() {
    _root['version'] = 1;
    _root['activeScope'] = (_root['activeScope'] as String?) ?? _guestScope;
    _ensureScope(_guestScope);
    _ensureScope(activeScope);
  }

  bool _hasNoGymOrWorkouts(Map<String, dynamic> data) {
    final gym = data['gym'];
    var hasGym = false;
    if (gym is Map) {
      final sheets = gym['sheets'];
      final history = gym['history'];
      if ((sheets is List && sheets.isNotEmpty) ||
          (history is List && history.isNotEmpty)) {
        hasGym = true;
      }
    }
    final workouts = data['workouts'];
    final hasWorkouts = workouts is List && workouts.isNotEmpty;
    return !hasGym && !hasWorkouts;
  }

  Set<String> _mergeScopeData(
    Map<String, dynamic> source,
    Map<String, dynamic> target,
  ) {
    final modifiedKeys = <String>{};

    // 1. Workouts
    final sourceWorkouts = source['workouts'];
    if (sourceWorkouts is List && sourceWorkouts.isNotEmpty) {
      final targetWorkouts = _ensureList(target, 'workouts');
      final seenSignatures = <String>{};
      for (final w in targetWorkouts) {
        if (w is Map) {
          seenSignatures.add('${w['date']}|${w['title']}|${w['totalSeconds']}');
        }
      }
      var workoutsAdded = false;
      for (final item in sourceWorkouts) {
        if (item is Map) {
          final sig = '${item['date']}|${item['title']}|${item['totalSeconds']}';
          if (seenSignatures.add(sig)) {
            targetWorkouts.add(_deepCopy(item));
            workoutsAdded = true;
          }
        }
      }
      if (workoutsAdded) modifiedKeys.add('workouts');
    }

    // 2. Gym
    final sourceGym = source['gym'];
    if (sourceGym is Map && sourceGym.isNotEmpty) {
      final targetGym = _ensureMap(target, 'gym');
      var gymModified = false;

      // sheets
      final sourceSheets = sourceGym['sheets'];
      if (sourceSheets is List && sourceSheets.isNotEmpty) {
        final targetSheets = _ensureList(targetGym, 'sheets');
        final existingSheetMap = <String, Map<String, dynamic>>{};
        final dedupedSheets = <dynamic>[];
        for (final s in targetSheets) {
          if (s is Map) {
            final id = '${s['id'] ?? s['name']}';
            if (!existingSheetMap.containsKey(id)) {
              existingSheetMap[id] = Map<String, dynamic>.from(s);
              dedupedSheets.add(s);
            }
          }
        }
        if (dedupedSheets.length != targetSheets.length) {
          targetSheets.clear();
          targetSheets.addAll(dedupedSheets);
          gymModified = true;
        }
        for (final s in sourceSheets) {
          if (s is Map) {
            final id = '${s['id'] ?? s['name']}';
            final existing = existingSheetMap[id];
            if (existing == null) {
              targetSheets.add(_deepCopy(s));
              existingSheetMap[id] = Map<String, dynamic>.from(s);
              gymModified = true;
            } else {
              final existingEx = existing['exercises'];
              final sourceEx = s['exercises'];
              if ((existingEx is! List || existingEx.isEmpty) &&
                  sourceEx is List &&
                  sourceEx.isNotEmpty) {
                existing['exercises'] = _deepCopy(sourceEx);
                gymModified = true;
              }
            }
          }
        }
      }

      // customExercises
      final sourceExercises = sourceGym['customExercises'];
      if (sourceExercises is List && sourceExercises.isNotEmpty) {
        final targetExercises = _ensureList(targetGym, 'customExercises');
        final existingIds = <String>{};
        final dedupedExercises = <dynamic>[];
        for (final e in targetExercises) {
          if (e is Map) {
            final id = '${e['id'] ?? e['name']}';
            if (existingIds.add(id)) {
              dedupedExercises.add(e);
            }
          }
        }
        if (dedupedExercises.length != targetExercises.length) {
          targetExercises.clear();
          targetExercises.addAll(dedupedExercises);
          gymModified = true;
        }
        for (final e in sourceExercises) {
          if (e is Map) {
            final id = '${e['id'] ?? e['name']}';
            if (existingIds.add(id)) {
              targetExercises.add(_deepCopy(e));
              gymModified = true;
            }
          }
        }
      }

      // history
      final sourceHistory = sourceGym['history'];
      if (sourceHistory is List && sourceHistory.isNotEmpty) {
        final targetHistory = _ensureList(targetGym, 'history');
        final existingSignatures = <String>{};
        for (final h in targetHistory) {
          if (h is Map) {
            existingSignatures.add(
              '${h['sheetId']}|${h['completedAt']}|${h['durationSeconds']}',
            );
          }
        }
        for (final h in sourceHistory) {
          if (h is Map) {
            final sig =
                '${h['sheetId']}|${h['completedAt']}|${h['durationSeconds']}';
            if (existingSignatures.add(sig)) {
              targetHistory.add(_deepCopy(h));
              gymModified = true;
            }
          }
        }
      }

      if (gymModified) modifiedKeys.add('gym');
    }

    // 3. Nutrition
    final sourceNutrition = source['nutrition'];
    if (sourceNutrition is Map && sourceNutrition.isNotEmpty) {
      final targetNutrition = _ensureMap(target, 'nutrition');
      var nutModified = false;

      // profile
      final sNutProfile = sourceNutrition['profile'];
      if (sNutProfile is Map && sNutProfile.isNotEmpty) {
        final tNutProfile = targetNutrition['profile'];
        if (tNutProfile is! Map || tNutProfile.isEmpty) {
          targetNutrition['profile'] = _deepCopy(sNutProfile);
          nutModified = true;
        }
      }

      // measurements
      final sMeasurements = sourceNutrition['measurements'];
      if (sMeasurements is List && sMeasurements.isNotEmpty) {
        final tMeasurements = _ensureList(targetNutrition, 'measurements');
        final seenDays = <String>{};
        for (final m in tMeasurements) {
          if (m is Map) seenDays.add('${m['day']}');
        }
        for (final m in sMeasurements) {
          if (m is Map && seenDays.add('${m['day']}')) {
            tMeasurements.add(_deepCopy(m));
            nutModified = true;
          }
        }
      }

      // waterByDay
      final sWater = sourceNutrition['waterByDay'];
      if (sWater is Map && sWater.isNotEmpty) {
        final tWater = _ensureMap(targetNutrition, 'waterByDay');
        for (final entry in sWater.entries) {
          if (!tWater.containsKey(entry.key)) {
            tWater[entry.key] = entry.value;
            nutModified = true;
          }
        }
      }

      // recipes
      final sRecipes = sourceNutrition['recipes'];
      if (sRecipes is List && sRecipes.isNotEmpty) {
        final tRecipes = _ensureList(targetNutrition, 'recipes');
        final seenIds = <String>{};
        for (final r in tRecipes) {
          if (r is Map) seenIds.add('${r['id'] ?? r['name']}');
        }
        for (final r in sRecipes) {
          if (r is Map && seenIds.add('${r['id'] ?? r['name']}')) {
            tRecipes.add(_deepCopy(r));
            nutModified = true;
          }
        }
      }

      // plannedMeals
      final sMeals = sourceNutrition['plannedMeals'];
      if (sMeals is List && sMeals.isNotEmpty) {
        final tMeals = _ensureList(targetNutrition, 'plannedMeals');
        final seenSlots = <String>{};
        for (final m in tMeals) {
          if (m is Map) seenSlots.add('${m['day']}|${m['slot']}');
        }
        for (final m in sMeals) {
          if (m is Map && seenSlots.add('${m['day']}|${m['slot']}')) {
            tMeals.add(_deepCopy(m));
            nutModified = true;
          }
        }
      }

      // customIngredients
      final sIngredients = sourceNutrition['customIngredients'];
      if (sIngredients is List && sIngredients.isNotEmpty) {
        final tIngredients = _ensureList(targetNutrition, 'customIngredients');
        final seenNames = <String>{};
        for (final ing in tIngredients) {
          if (ing is Map) seenNames.add('${ing['name']}');
        }
        for (final ing in sIngredients) {
          if (ing is Map && seenNames.add('${ing['name']}')) {
            tIngredients.add(_deepCopy(ing));
            nutModified = true;
          }
        }
      }

      // lists: hiddenDefaultRecipeIds, checkedShoppingItems
      for (final listKey in ['hiddenDefaultRecipeIds', 'checkedShoppingItems']) {
        final sList = sourceNutrition[listKey];
        if (sList is List && sList.isNotEmpty) {
          final tList = _ensureList(targetNutrition, listKey);
          final seenItems = tList.toSet();
          for (final item in sList) {
            if (seenItems.add(item)) {
              tList.add(item);
              nutModified = true;
            }
          }
        }
      }

      // map: ingredientPrices
      final sPrices = sourceNutrition['ingredientPrices'];
      if (sPrices is Map && sPrices.isNotEmpty) {
        final tPrices = _ensureMap(targetNutrition, 'ingredientPrices');
        for (final entry in sPrices.entries) {
          if (!tPrices.containsKey(entry.key)) {
            tPrices[entry.key] = entry.value;
            nutModified = true;
          }
        }
      }

      if (nutModified) modifiedKeys.add('nutrition');
    }

    // 4. Shoes
    final sourceShoes = source['shoes'];
    if (sourceShoes is List && sourceShoes.isNotEmpty) {
      final targetShoes = _ensureList(target, 'shoes');
      final seenIds = <String>{};
      for (final s in targetShoes) {
        if (s is Map) seenIds.add('${s['id']}');
      }
      var shoeAdded = false;
      for (final item in sourceShoes) {
        if (item is Map && seenIds.add('${item['id']}')) {
          targetShoes.add(_deepCopy(item));
          shoeAdded = true;
        }
      }
      if (shoeAdded) modifiedKeys.add('shoes');
    }

    // 5. Custom Workouts
    final sourceCustom = source['customWorkouts'];
    if (sourceCustom is List && sourceCustom.isNotEmpty) {
      final targetCustom = _ensureList(target, 'customWorkouts');
      final seenTitles = <String>{};
      for (final c in targetCustom) {
        if (c is Map) seenTitles.add('${c['title']}');
      }
      var customAdded = false;
      for (final item in sourceCustom) {
        if (item is Map && seenTitles.add('${item['title']}')) {
          targetCustom.add(_deepCopy(item));
          customAdded = true;
        }
      }
      if (customAdded) modifiedKeys.add('customWorkouts');
    }

    // 6. Weekly Routine
    final sourceRoutine = source['weeklyRoutine'];
    if (sourceRoutine is List && sourceRoutine.isNotEmpty) {
      final targetRoutine = target['weeklyRoutine'];
      if (targetRoutine is! List || targetRoutine.isEmpty) {
        target['weeklyRoutine'] = _deepCopy(sourceRoutine);
        modifiedKeys.add('weeklyRoutine');
      }
    }

    // 7. Goal
    final sourceGoal = source['goal'];
    if (sourceGoal is Map && sourceGoal.isNotEmpty) {
      final targetGoal = target['goal'];
      if (targetGoal is! Map || targetGoal.isEmpty) {
        target['goal'] = _deepCopy(sourceGoal);
        modifiedKeys.add('goal');
      }
    }

    // 8. Profile
    final sourceProfile = source['profile'];
    if (sourceProfile is Map && sourceProfile.isNotEmpty) {
      final targetProfile = target['profile'];
      if (targetProfile is! Map || targetProfile.isEmpty) {
        target['profile'] = _deepCopy(sourceProfile);
        modifiedKeys.add('profile');
      } else {
        final tProf = targetProfile as Map<String, dynamic>;
        final sProf = sourceProfile as Map<String, dynamic>;
        var profMod = false;
        if ((tProf['photoPath'] == null || '${tProf['photoPath']}'.isEmpty) &&
            sProf['photoPath'] != null &&
            '${sProf['photoPath']}'.isNotEmpty) {
          tProf['photoPath'] = sProf['photoPath'];
          profMod = true;
        }
        if ((tProf['selectedTitle'] == null ||
                '${tProf['selectedTitle']}'.isEmpty) &&
            sProf['selectedTitle'] != null &&
            '${sProf['selectedTitle']}'.isNotEmpty) {
          tProf['selectedTitle'] = sProf['selectedTitle'];
          profMod = true;
        }
        if (profMod) modifiedKeys.add('profile');
      }
    }

    // 9. Quick Activity Shortcuts
    final sourceShortcuts = source['quickActivityShortcuts'];
    if (sourceShortcuts is List && sourceShortcuts.isNotEmpty) {
      final targetShortcuts = target['quickActivityShortcuts'];
      if (targetShortcuts is! List || targetShortcuts.isEmpty) {
        target['quickActivityShortcuts'] = _deepCopy(sourceShortcuts);
        modifiedKeys.add('quickActivityShortcuts');
      }
    }

    // 10. Fallback for any other top-level keys
    for (final entry in source.entries) {
      if (!target.containsKey(entry.key) && entry.value != null) {
        target[entry.key] = _deepCopy(entry.value);
        modifiedKeys.add(entry.key);
      }
    }

    return modifiedKeys;
  }

  Map<String, dynamic> _ensureMap(Map<String, dynamic> parent, String key) {
    final value = parent[key];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      final converted = Map<String, dynamic>.from(value);
      parent[key] = converted;
      return converted;
    }
    final converted = <String, dynamic>{};
    parent[key] = converted;
    return converted;
  }

  List<dynamic> _ensureList(Map<String, dynamic> parent, String key) {
    final value = parent[key];
    if (value is List) return value;
    final list = <dynamic>[];
    parent[key] = list;
    return list;
  }

  Future<void> _persist() {
    final storage = _persistence;
    if (!_initialized || storage == null) return Future.value();

    // A transient persistence failure must not permanently poison later writes.
    _writeQueue = _writeQueue
        .catchError((Object _) {})
        .then((_) => storage.write(jsonEncode(_root)));
    return _writeQueue;
  }

  dynamic _deepCopy(dynamic value) {
    if (value == null) return null;
    return jsonDecode(jsonEncode(value));
  }
}
