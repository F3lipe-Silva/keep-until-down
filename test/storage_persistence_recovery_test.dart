import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
import 'package:keepuntildown/services/storage_persistence.dart';
import 'package:keepuntildown/services/storage_persistence_io.dart';

String sample(String name) => jsonEncode({
  'version': 1,
  'activeScope': 'guest',
  'scopes': {
    'guest': {
      'data': {'profile': name},
      'dirty': true,
      'revision': 1,
    },
  },
});

class _CorruptStorage implements StoragePersistence {
  @override
  Future<String?> read() async => '{broken';

  @override
  Future<void> write(String value) async {}
}

void main() {
  test('recovers the previous valid file after corruption', () async {
    final directory = await Directory.systemTemp.createTemp('stride-backup-');
    addTearDown(() => directory.delete(recursive: true));
    final persistence = await createStoragePersistence(
      directoryPath: directory.path,
    );
    final file = File('${directory.path}/keep_until_down_local.json');

    await persistence.write(sample('primeiro'));
    await persistence.write(sample('segundo'));
    expect(await File('${file.path}.bak').readAsString(), sample('primeiro'));

    await file.writeAsString('{broken');
    expect(await persistence.read(), sample('primeiro'));

    await persistence.write(sample('terceiro'));
    expect(await persistence.read(), sample('terceiro'));
    expect(await File('${file.path}.bak').readAsString(), sample('primeiro'));

    await file.writeAsString('{broken');
    await File('${file.path}.bak').writeAsString('{also broken');
    await expectLater(persistence.read(), throwsFormatException);
  });

  test('never silently resets unreadable local data', () async {
    await expectLater(
      LocalStorageService().initialize(storage: _CorruptStorage()),
      throwsFormatException,
    );
  });
}
