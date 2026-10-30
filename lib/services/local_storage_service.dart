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
    bool mergeDirtyGuest = true,
  }) async {
    await initialize();
    final scope = 'user:$userId';
    _ensureScope(scope);

    if (mergeDirtyGuest) {
      final guest = _scopeMap(_guestScope);
      if ((guest['dirty'] as bool?) == true) {
        final userScope = _scopeMap(scope);
        final guestData = _dataForScope(guest);
        final userData = _dataForScope(userScope);
        final guestKeys = _dirtyKeysForScope(guest);
        final keysToMerge = guestKeys.isEmpty
            ? guestData.keys.toSet()
            : guestKeys;

        for (final key in keysToMerge) {
          if (guestData.containsKey(key)) {
            userData[key] = _deepCopy(guestData[key]);
          }
        }

        final userDirtyKeys = _dirtyKeysForScope(userScope)
          ..addAll(keysToMerge);
        userScope['dirty'] = userDirtyKeys.isNotEmpty;
        userScope['dirtyKeys'] = userDirtyKeys.toList()..sort();
        if (keysToMerge.isNotEmpty) {
          userScope['revision'] = ((userScope['revision'] as int?) ?? 0) + 1;
        }

        // The data is now safely copied into the user scope. Keeping the guest
        // scope clean prevents the same old snapshot from being merged again
        // on every future login; new guest edits will mark it dirty again.
        guest['dirty'] = false;
        guest['dirtyKeys'] = <String>[];
      }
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
