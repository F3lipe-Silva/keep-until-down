import 'package:appwrite/appwrite.dart';

import 'appwrite_client_web.dart'
    if (dart.library.io) 'appwrite_client_io.dart';

/// Central Appwrite configuration for the Stride Pro app.
///
/// The defaults point at the self-hosted Appwrite instance used during
/// development. For a production build, override them with:
///
/// `flutter build ... --dart-define=APPWRITE_ENDPOINT=https://... \
///   --dart-define=APPWRITE_PROJECT_ID=...`
///
/// App data is stored record by record in the `user_entities` table, with
/// chunked payloads and row-level permissions per account.
class AppwriteService {
  static const String endpoint = String.fromEnvironment(
    'APPWRITE_ENDPOINT',
    defaultValue: 'https://192.168.1.109/v1',
  );
  static const String projectId = String.fromEnvironment(
    'APPWRITE_PROJECT_ID',
    defaultValue: '6ae61143000585bdedde',
  );
  static const bool selfSigned = bool.fromEnvironment(
    'APPWRITE_SELF_SIGNED',
    defaultValue: true,
  );
  static const String databaseId = 'keepuntildown';

  static final Client client = createAppwriteClient(
    selfSigned: selfSigned,
  ).setEndpoint(endpoint).setProject(projectId);

  /// TablesDB is the current Appwrite API for databases, tables and rows.
  static final TablesDB tables = TablesDB(client);
}
