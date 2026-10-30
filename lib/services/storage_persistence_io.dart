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
  Future<String?> read() async {
    final backup = File('${file.path}.bak');
    final primary = await file.exists() ? await file.readAsString() : null;
    if (isValidStoragePayload(primary)) return primary;

    final saved = await backup.exists() ? await backup.readAsString() : null;
    if (isValidStoragePayload(saved)) return saved;
    if (primary == null && saved == null) return null;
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
    final temporary = File('${file.path}.tmp');
    final backup = File('${file.path}.bak');
    await temporary.writeAsString(value, flush: true);
    if (await file.exists() &&
        isValidStoragePayload(await file.readAsString())) {
      await file.copy(backup.path);
    }
    try {
      await temporary.rename(file.path);
    } on FileSystemException {
      if (!await file.exists() ||
          !await backup.exists() ||
          !isValidStoragePayload(await backup.readAsString())) {
        rethrow;
      }
      await file.delete();
      await temporary.rename(file.path);
    }
  }
}
