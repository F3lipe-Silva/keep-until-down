import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'storage_persistence.dart';

Future<StoragePersistence> createStoragePersistence({
  String? directoryPath,
}) async {
  final directory = directoryPath == null
      ? await getApplicationSupportDirectory()
      : Directory(directoryPath);
  await directory.create(recursive: true);
  return _FilePersistence(
    File(
      '${directory.path}${Platform.pathSeparator}keep_until_down_local.json',
    ),
  );
}

class _FilePersistence implements StoragePersistence {
  final File file;
  _FilePersistence(this.file);

  @override
  Future<String?> read() async =>
      await file.exists() ? file.readAsString() : null;

  @override
  Future<void> write(String value) async {
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(value, flush: true);
    try {
      await temporary.rename(file.path);
    } on FileSystemException {
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    }
  }
}
