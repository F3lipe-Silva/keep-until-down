import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/services/cloud_sync_service.dart';

void main() {
  test('accepts changes when remote generation is still current', () {
    final merged = resolveSyncData(
      remoteData: {
        'profile': {'name': 'A'},
        'goal': 20,
      },
      remoteGeneration: 'v1',
      localData: {
        'profile': {'name': 'B'},
        'goal': 20,
      },
      localIsDirty: true,
      dirtyKeys: {'profile'},
      knownGeneration: 'v1',
    );
    expect(merged, {
      'profile': {'name': 'B'},
      'goal': 20,
    });
  });

  test('refuses to overwrite another device edits to the same category', () {
    expect(
      () => resolveSyncData(
        remoteData: {
          'gym': [1, 2],
        },
        remoteGeneration: 'v2',
        localData: {
          'gym': [1, 3],
        },
        localIsDirty: true,
        dirtyKeys: {'gym'},
        knownGeneration: 'v1',
      ),
      throwsStateError,
    );
  });

  test('permits first-time merge of a new guest category', () {
    final result = resolveSyncData(
      remoteData: {
        'profile': {'name': 'A'},
      },
      remoteGeneration: 'v1',
      localData: {
        'goal': {'km': 10},
      },
      localIsDirty: true,
      dirtyKeys: {'goal'},
      knownGeneration: null,
    );
    expect(result, {
      'profile': {'name': 'A'},
      'goal': {'km': 10},
    });
  });

  test('refuses unknown guest overwrite of existing cloud category', () {
    expect(
      () => resolveSyncData(
        remoteData: {'goal': 20},
        remoteGeneration: 'v1',
        localData: {'goal': 30},
        localIsDirty: true,
        dirtyKeys: {'goal'},
        knownGeneration: null,
      ),
      throwsStateError,
    );
  });

  test('prevents resurrecting a deleted cloud snapshot', () {
    expect(
      () => resolveSyncData(
        remoteData: null,
        remoteGeneration: null,
        localData: {'goal': 30},
        localIsDirty: true,
        dirtyKeys: {'goal'},
        knownGeneration: 'v1',
      ),
      throwsStateError,
    );
  });
}
