abstract class StoragePersistence {
  Future<String?> read();
  Future<void> write(String value);
}
