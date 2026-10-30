import 'dart:convert';

abstract class StoragePersistence {
  Future<String?> read();
  Future<void> write(String value);
}

bool isValidStoragePayload(String? value) {
  if (value == null) return false;
  try {
    final root = jsonDecode(value);
    if (root is! Map ||
        root['activeScope'] is! String ||
        root['scopes'] is! Map) {
      return false;
    }
    final scopes = root['scopes'] as Map;
    if (!scopes.containsKey(root['activeScope'])) return false;
    return scopes.values.every((scope) => scope is Map && scope['data'] is Map);
  } catch (_) {
    return false;
  }
}
