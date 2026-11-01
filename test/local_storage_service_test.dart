import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/services/local_storage_service.dart';

void main() {
  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('kud-local-storage-');
  });

  tearDownAll(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  test('guest edits migrate once to the authenticated user scope', () async {
    final storage = LocalStorageService();
    await storage.initialize(directory: directory);

    await storage.write('goal', {'weeklyGoalKm': 25.0});
    await storage.write('workouts', [
      {'title': 'Treino offline'},
    ]);

    expect(storage.activeScope, 'guest');
    expect(storage.isDirty, isTrue);
    expect(storage.dirtyKeys, {'goal', 'workouts'});
    final revisionAfterGuestWrites = storage.revision;
    expect(revisionAfterGuestWrites, greaterThan(0));

    await storage.switchToUser('user-1', mergeDirtyGuest: true);

    expect(storage.activeScope, 'user:user-1');
    expect(storage.isDirty, isTrue);
    expect(storage.revision, greaterThan(0));
    expect(storage.dirtyKeys, {'goal', 'workouts'});
    expect(storage.read('goal'), {'weeklyGoalKm': 25.0});
    expect(storage.read('workouts'), [
      {'title': 'Treino offline'},
    ]);

    await storage.switchToGuest();
    expect(storage.isDirty, isFalse);

    await storage.switchToUser('user-1', mergeDirtyGuest: true);
    expect(storage.read('goal'), {'weeklyGoalKm': 25.0});
    expect(storage.isDirty, isTrue);

    await storage.replaceActiveData({
      'goal': {'weeklyGoalKm': 30.0},
      'profile': {'name': 'Felipe'},
    });

    expect(storage.isDirty, isFalse);
    expect(storage.dirtyKeys, isEmpty);
    expect(storage.read('goal'), {'weeklyGoalKm': 30.0});
    expect(storage.read('profile'), {'name': 'Felipe'});
  });

  test('sync cannot overwrite a newer local CRUD change', () async {
    final storage = LocalStorageService();
    await storage.switchToGuest();
    await storage.write('workouts', [
      {'title': 'A'},
    ]);

    final scope = storage.activeScope;
    final syncRevision = storage.revision;

    await storage.write('workouts', <Map<String, dynamic>>[]);

    final applied = await storage.replaceActiveDataIfUnchanged(
      {
        'workouts': [
          {'title': 'A'},
        ],
      },
      expectedScope: scope,
      expectedRevision: syncRevision,
    );

    expect(applied, isFalse);
    expect(storage.read('workouts'), isEmpty);
    expect(storage.isDirty, isTrue);
  });

  test('records sync base without clearing edits made during upload', () async {
    final storage = LocalStorageService();
    await storage.switchToUser('user-sync-test', mergeDirtyGuest: false);
    await storage.write('goal', 20);
    final previousRevision = storage.revision;

    await storage.recordSyncGeneration(storage.activeScope, 'uploaded-v1');

    expect(storage.syncGeneration, 'uploaded-v1');
    expect(storage.isDirty, isTrue);
    expect(storage.dirtyKeys, contains('goal'));
    expect(storage.revision, previousRevision);
  });

  test('notifies only user-facing writes for cloud sync scheduling', () async {
    final storage = LocalStorageService();
    await storage.switchToGuest();
    var writes = 0;
    storage.onLocalWrite = () => writes++;

    try {
      await storage.write('goal', 20);
      expect(writes, 1);

      await storage.write('goal', 20, markDirty: false);
      expect(writes, 1);
    } finally {
      storage.onLocalWrite = null;
    }
  });
}
