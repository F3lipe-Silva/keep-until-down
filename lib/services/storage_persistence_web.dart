// The web build needs browser persistence: dart:io File is unavailable in JS.
import 'package:web/web.dart' as web;

import 'storage_persistence.dart';

Future<StoragePersistence> createStoragePersistence({
  String? directoryPath,
}) async => _BrowserPersistence();

class _BrowserPersistence implements StoragePersistence {
  static const key = 'keep_until_down_local.json';
  static const backupKey = '$key.bak';

  @override
  Future<String?> read() async {
    final primary = web.window.localStorage.getItem(key);
    if (isValidStoragePayload(primary)) return primary;
    final backup = web.window.localStorage.getItem(backupKey);
    if (isValidStoragePayload(backup)) return backup;
    if (primary == null && backup == null) return null;
    throw const FormatException(
      'Dados locais corrompidos e sem backup válido.',
    );
  }

  @override
  Future<void> write(String value) async {
    if (!isValidStoragePayload(value)) {
      throw const FormatException(
        'Tentativa de salvar dados locais inválidos.',
      );
    }
    final previous = web.window.localStorage.getItem(key);
    if (isValidStoragePayload(previous)) {
      web.window.localStorage.setItem(backupKey, previous!);
    }
    web.window.localStorage.setItem(key, value);
  }
}
