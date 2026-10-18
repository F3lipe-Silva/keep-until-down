// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter/foundation.dart';

import 'appwrite_service.dart';
import 'auth_service.dart';
import 'local_storage_service.dart';

class CloudSyncService extends ChangeNotifier {
  CloudSyncService._();

  static final CloudSyncService _instance = CloudSyncService._();

  factory CloudSyncService() => _instance;

  static const String _collection = 'user_sync_snapshots';
  static const int _chunkSize = 80000;

  Timer? _debounce;
  Future<void>? _inFlight;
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
    if (running != null) return running;
    late final Future<void> future;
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
    if (user == null) return;

    final local = LocalStorageService();
    await local.initialize();

    try {
      final remote = await _readLatestSnapshot();
      final localScope = local.activeScope;
      final localRevision = local.revision;
      final localData = local.exportActiveData();
      final localWasDirty = local.isDirty;
      final localDirtyKeys = local.dirtyKeys;

      Map<String, dynamic> resolved;
      if (remote == null) {
        resolved = localData;
      } else if (localWasDirty) {
        resolved = Map<String, dynamic>.from(remote);
        final keys = localDirtyKeys.isEmpty
            ? localData.keys.toSet()
            : localDirtyKeys;
        for (final key in keys) {
          if (localData.containsKey(key)) {
            resolved[key] = localData[key];
          }
        }
      } else {
        resolved = remote;
      }

      // Never mark local changes as clean before Appwrite confirms the new
      // snapshot. Otherwise a failed upload can make an older remote snapshot
      // win on the next sync and resurrect a deleted/edited item.
      if (remote == null || localWasDirty) {
        await _writeSnapshot(resolved, user.id);
      }

      final applied = await local.replaceActiveDataIfUnchanged(
        resolved,
        expectedScope: localScope,
        expectedRevision: localRevision,
      );

      // A CRUD operation happened while this sync was in flight. Preserve the
      // newer local state and schedule another pass instead of overwriting it.
      if (!applied) {
        scheduleSync();
      }
      _lastSyncAt = DateTime.now();
      _lastError = null;
      notifyListeners();
    } catch (error) {
      _lastError = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> _readLatestSnapshot() async {
    final documents = await _listAllSyncDocuments();
    if (documents.isEmpty) return null;

    final groups = <String, List<Document>>{};
    for (final doc in documents) {
      final generation = doc.data['generation'] as String?;
      if (generation == null || generation.isEmpty) continue;
      groups.putIfAbsent(generation, () => []).add(doc);
    }

    final generations = groups.keys.toList()..sort((a, b) => b.compareTo(a));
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

      final decoded = jsonDecode(buffer.toString());
      if (decoded is Map && decoded['data'] is Map) {
        return Map<String, dynamic>.from(decoded['data'] as Map);
      }
    }

    return null;
  }

  Future<void> _writeSnapshot(Map<String, dynamic> data, String userId) async {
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

    final existing = await _listAllSyncDocuments();
    for (final doc in existing) {
      if (doc.data['generation'] == generation) continue;
      try {
        await AppwriteService.database.deleteDocument(
          databaseId: AppwriteService.databaseId,
          collectionId: _collection,
          documentId: doc.$id,
        );
      } catch (_) {}
    }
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
