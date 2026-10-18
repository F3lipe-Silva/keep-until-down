// The web build needs browser persistence: dart:io File is unavailable in JS.
import 'package:web/web.dart' as web;

import 'storage_persistence.dart';

Future<StoragePersistence> createStoragePersistence({
  String? directoryPath,
}) async => _BrowserPersistence();

class _BrowserPersistence implements StoragePersistence {
  static const key = 'keep_until_down_local.json';

  @override
  Future<String?> read() async => web.window.localStorage.getItem(key);

  @override
  Future<void> write(String value) async {
    web.window.localStorage.setItem(key, value);
  }
}
