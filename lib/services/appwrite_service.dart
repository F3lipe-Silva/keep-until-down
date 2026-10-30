import 'package:appwrite/appwrite.dart';

import 'appwrite_client_web.dart'
    if (dart.library.io) 'appwrite_client_io.dart';

/// Central Appwrite configuration for the Keep Until Down app.
///
/// Endpoint and project ID point to the self-hosted Appwrite instance.
/// The Databases service is used against the legacy collections created
/// for this app (see the `keepuntildown` database).
class AppwriteService {
  static const String endpoint = 'https://api.nozdog.xyz/v1';
  static const String projectId = '6a6f43510000095d6773';
  static const String databaseId = 'keepuntildown';

  static final Client client = createAppwriteClient()
      .setEndpoint(endpoint)
      .setProject(projectId);

  // The SDK deprecates Databases in favor of TablesDB, but this instance
  // stores app data in the legacy collections created via the MCP.
  // ignore: deprecated_member_use
  static final Databases database = Databases(client);
}
