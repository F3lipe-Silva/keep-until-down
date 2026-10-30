// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter/foundation.dart';

import 'appwrite_service.dart';
import 'auth_service.dart';
import 'local_storage_service.dart';

class _SyncSnapshot {
  final String generation;
  final Map<String, dynamic> data;
  const _SyncSnapshot(this.generation, this.data);
}

/// Preserve pending local edits when another device uploaded a newer version.
/// Without a common baseline, changes to an existing category cannot be merged
/// safely; the local copy stays intact for manual conflict recovery.
@visibleForTesting
Map<String, dynamic> resolveSyncData({
  required Map<String, dynamic>? remoteData,
  required String? remoteGeneration,
  required Map<String, dynamic> localData,
  required bool localIsDirty,
  required Set<String> dirtyKeys,
  required String? knownGeneration,
}) {
  if (remoteData == null) {
    if (knownGeneration != null) {
      throw StateError(
        'O backup na nuvem desapareceu. Sincronização interrompida para proteger os dados locais.',
      );
    }
    return localData;
  }
  if (!localIsDirty) return remoteData;

  final keys = dirtyKeys.isEmpty ? localData.keys.toSet() : dirtyKeys;
  if (remoteGeneration != knownGeneration) {
    for (final key in keys) {
      final differs = jsonEncode(remoteData[key]) != jsonEncode(localData[key]);
      if (differs && (knownGeneration != null || remoteData.containsKey(key))) {
        throw StateError(
          'Conflito na sincronização de "$key": há alterações de outro dispositivo. '
          'Os dados locais foram preservados.',
        );
      }
    }
  }
  final resolved = Map<String, dynamic>.from(remoteData);
  for (final key in keys) {
    if (localData.containsKey(key)) resolved[key] = localData[key];
  }
  return resolved;
}

class CloudSyncService extends ChangeNotifier {
  CloudSyncService._();

  static final CloudSyncService _instance = CloudSyncService._();

  factory CloudSyncService() => _instance;

  static const String _collection = 'user_sync_snapshots';
  static const int _chunkSize = 80000;

  Timer? _debounce;
  Future<void>? _inFlight;
  AppUser? _inFlightUser;
  DateTime? _lastSyncAt;
  String? _lastError;

  DateTime? get lastSyncAt => _lastSyncAt;
  String? get lastError => _lastError;
  bool get isSyncing => _inFlight != null;

  void scheduleSync() {
    if (!AuthService().isAuthenticated || AuthService().isOfflineSession) {
      return;
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () {
      unawaited(syncNow().catchError((_) {}));
    });
  }

  Future<void> syncNow() {
    final running = _inFlight;
    if (running != null) {
      if (identical(_inFlightUser, AuthService().user)) return running;
      // A new login must not join an upload belonging to the previous session.
      return running.catchError((Object _) {}).then((_) => syncNow());
    }
    late final Future<void> future;
    _inFlightUser = AuthService().user;
    future = _syncNowInternal().whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
        notifyListeners();
      }
    });
    _inFlight = future;
    notifyListeners();
    return future;
  }

  Future<void> _syncNowInternal() async {
    final auth = AuthService();
    final user = auth.user;
    if (user == null || auth.isOfflineSession) return;

    final local = LocalStorageService();
    await local.initialize();

    bool accountUnchanged(String scope) =>
        auth.user?.id == user.id &&
        !auth.isOfflineSession &&
        local.activeScope == scope;

    try {
      final localScope = local.activeScope;
      final localRevision = local.revision;
      final localData = local.exportActiveData();
      final localWasDirty = local.isDirty;
      final localDirtyKeys = local.dirtyKeys;

      if (!accountUnchanged(localScope) || localScope != 'user:${user.id}') {
        return;
      }
      final remote = await _readLatestSnapshot();
      if (!accountUnchanged(localScope)) return;

      final resolved = resolveSyncData(
        remoteData: remote?.data,
        remoteGeneration: remote?.generation,
        localData: localData,
        localIsDirty: localWasDirty,
        dirtyKeys: localDirtyKeys,
        knownGeneration: local.syncGeneration,
      );

      // Never mark local changes as clean before Appwrite confirms the new
      // snapshot. Otherwise a failed upload can make an older remote snapshot
      // win on the next sync and resurrect a deleted/edited item.
      var syncedGeneration = remote?.generation;
      if (remote == null || localWasDirty) {
        if (local.activeScope != localScope ||
            local.revision != localRevision ||
            !accountUnchanged(localScope)) {
          scheduleSync();
          return;
        }
        syncedGeneration = await _writeSnapshot(
          resolved,
          user.id,
          () => accountUnchanged(localScope),
        );
      }

      if (!accountUnchanged(localScope)) return;

      final applied = await local.replaceActiveDataIfUnchanged(
        resolved,
        expectedScope: localScope,
        expectedRevision: localRevision,
        syncGeneration: syncedGeneration,
      );

      // A CRUD operation happened while this sync was in flight. Preserve the
      // newer local state and schedule another pass instead of overwriting it.
      if (!applied) {
        if (syncedGeneration != null && accountUnchanged(localScope)) {
          await local.recordSyncGeneration(localScope, syncedGeneration);
        }
        scheduleSync();
      }
      if (applied) {
        _lastSyncAt = DateTime.now();
        _lastError = null;
      }
      notifyListeners();
    } catch (error) {
      _lastError = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<_SyncSnapshot?> _readLatestSnapshot() async {
    final documents = await _listAllSyncDocuments();
    if (documents.isEmpty) return null;

    final groups = <String, List<Document>>{};
    for (final doc in documents) {
      final generation = doc.data['generation'] as String?;
      if (generation == null || generation.isEmpty) continue;
      groups.putIfAbsent(generation, () => []).add(doc);
    }

    final generations = groups.keys.toList()
      ..sort(
        (a, b) => _generationTimestamp(
          groups[b]!,
        ).compareTo(_generationTimestamp(groups[a]!)),
      );
    for (final generation in generations) {
      final docs = groups[generation]!;
      final pieces = <int, String>{};
      int? expected;
      for (final doc in docs) {
        if (doc.data['generation'] != generation) continue;
        final index = doc.data['chunkIndex'] as int?;
        final total = doc.data['chunkCount'] as int?;
        if (index == null || total == null || total <= 0) continue;
        expected ??= total;
        pieces[index] = doc.data['payload'] as String? ?? '';
      }
      if (expected == null || pieces.length != expected) continue;

      final buffer = StringBuffer();
      var complete = true;
      for (var i = 0; i < expected; i++) {
        final piece = pieces[i];
        if (piece == null) {
          complete = false;
          break;
        }
        buffer.write(piece);
      }
      if (!complete) continue;

      try {
        final decoded = jsonDecode(buffer.toString());
        if (decoded is Map && decoded['data'] is Map) {
          return _SyncSnapshot(
            generation,
            Map<String, dynamic>.from(decoded['data'] as Map),
          );
        }
      } on FormatException {
        // An interrupted upload may leave unusable chunks; try an older backup.
      }
    }

    throw StateError(
      'Há snapshots na nuvem, mas nenhum backup completo e válido.',
    );
  }

  String _generationTimestamp(List<Document> docs) => docs
      .map((doc) => doc.$createdAt)
      .reduce((a, b) => a.compareTo(b) > 0 ? a : b);

  Future<String> _writeSnapshot(
    Map<String, dynamic> data,
    String userId,
    bool Function() accountUnchanged,
  ) async {
    final payload = jsonEncode({
      'version': 1,
      'savedAt': DateTime.now().toUtc().toIso8601String(),
      'data': data,
    });
    final chunks = <String>[];
    for (var start = 0; start < payload.length; start += _chunkSize) {
      final end = (start + _chunkSize).clamp(0, payload.length).toInt();
      chunks.add(payload.substring(start, end));
    }
    if (chunks.isEmpty) chunks.add('{}');

    final generation = DateTime.now().microsecondsSinceEpoch.toString();
    final permissions = [
      Permission.read(Role.user(userId)),
      Permission.update(Role.user(userId)),
      Permission.delete(Role.user(userId)),
    ];

    final created = <String>[];
    try {
      for (var i = 0; i < chunks.length; i++) {
        if (!accountUnchanged()) {
          throw StateError('Conta alterada durante a sincronização.');
        }
        final doc = await AppwriteService.database.createDocument(
          databaseId: AppwriteService.databaseId,
          collectionId: _collection,
          documentId: ID.unique(),
          permissions: permissions,
          data: {
            'generation': generation,
            'chunkIndex': i,
            'chunkCount': chunks.length,
            'payload': chunks[i],
            'savedAt': DateTime.now().toUtc().toIso8601String(),
          },
        );
        created.add(doc.$id);
      }
    } catch (_) {
      for (final id in created) {
        try {
          await AppwriteService.database.deleteDocument(
            databaseId: AppwriteService.databaseId,
            collectionId: _collection,
            documentId: id,
          );
        } catch (_) {}
      }
      rethrow;
    }

    if (accountUnchanged()) {
      // Cleanup is best effort: an already uploaded snapshot must still be
      // acknowledged if listing or deleting old backups fails.
      try {
        final existing = await _listAllSyncDocuments();
        final groups = <String, List<Document>>{};
        for (final doc in existing) {
          final key = doc.data['generation'] as String?;
          if (key != null) groups.putIfAbsent(key, () => []).add(doc);
        }
        // An upload from another device may still be incomplete. Do not count
        // or delete it when rotating the last three complete backups.
        final generations =
            groups.keys.where((key) {
              final docs = groups[key]!;
              final count = docs.first.data['chunkCount'];
              if (count is! int || count <= 0 || docs.length != count) {
                return false;
              }
              return docs.map((doc) => doc.data['chunkIndex']).toSet().length ==
                  count;
            }).toList()..sort(
              (a, b) => _generationTimestamp(
                groups[b]!,
              ).compareTo(_generationTimestamp(groups[a]!)),
            );
        // Keep three recoverable generations, including the one just uploaded.
        for (final old in generations.skip(3)) {
          for (final doc in groups[old]!) {
            if (!accountUnchanged()) return generation;
            try {
              await AppwriteService.database.deleteDocument(
                databaseId: AppwriteService.databaseId,
                collectionId: _collection,
                documentId: doc.$id,
              );
            } catch (_) {}
          }
        }
      } catch (_) {}
    }
    return generation;
  }

  Future<List<Document>> _listAllSyncDocuments() async {
    final result = <Document>[];
    var offset = 0;
    const limit = 100;
    while (true) {
      final page = await AppwriteService.database.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        queries: [Query.limit(limit), Query.offset(offset)],
        total: false,
      );
      result.addAll(page.documents);
      if (page.documents.length < limit) break;
      offset += limit;
    }
    return result;
  }
}
