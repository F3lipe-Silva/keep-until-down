import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/services/appwrite_service.dart';
import 'package:keepuntildown/services/auth_service.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
import 'package:keepuntildown/services/normalized_data_projector.dart';
import 'package:keepuntildown/services/storage_persistence.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _MemoryStorage implements StoragePersistence {
  String? content;

  @override
  Future<String?> read() async => content;

  @override
  Future<void> write(String data) async => content = data;
}

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String path = Directory.systemTemp
      .createTempSync('stride-sync-test-')
      .path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;

  @override
  Future<String?> getApplicationSupportPath() async => path;

  @override
  Future<String?> getTemporaryPath() async => path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  PathProviderPlatform.instance = _FakePathProvider();
  const runIntegrationTests = bool.fromEnvironment('RUN_APPWRITE_TESTS');
  const integrationSkip =
      'Requer Appwrite real. Execute com --dart-define=RUN_APPWRITE_TESTS=true.';

  test(
    'entity sync uploads and restores all record types on a second device',
    () async {
      const email = 'sync-test@stridepro.local';
      const password = 'SyncTest12345!';
      final auth = AuthService();
      final local = LocalStorageService();
      await local.initialize(storage: _MemoryStorage());

      try {
        try {
          await auth.login(email: email, password: password);
        } on AppwriteException catch (error) {
          if (error.type != 'user_invalid_credentials') rethrow;
          await auth.register(
            email: email,
            password: password,
            name: 'Sync Test',
          );
        }

        await local.replaceActiveData({
          'profile': {'name': 'Sync Test'},
          'goal': {'weeklyGoalKm': 25.0, 'weeklyTrainingDays': 5},
          'quickActivityShortcuts': ['run', 'walk', 'treadmill'],
          'weeklyRoutine': [
            {'dayIndex': 0, 'title': 'Descanso', 'type': 'rest'},
            {'dayIndex': 6, 'title': 'Sábado', 'type': 'cardio'},
          ],
          'shoes': [
            {
              'id': 'sync-shoe',
              'brand': 'Test',
              'name': 'Runner',
              'mileageKm': 0.0,
              'maxMileageKm': 800.0,
              'isActive': true,
            },
          ],
          'workouts': [
            {
              'title': 'Treino de sincronização',
              'date': '2026-10-31T07:00:00.000',
              'totalSeconds': 1800,
              'path': [],
              'splits': [],
            },
          ],
          'customWorkouts': [
            {'title': 'Plano sync', 'modality': 'run', 'intervals': []},
          ],
          'gym': {
            'exerciseCatalogVersion': 3,
            'sheets': [
              {'id': 'sync-sheet', 'name': 'Ficha sync', 'exercises': []},
            ],
            'customExercises': [
              {
                'id': 'sync-exercise',
                'name': 'Exercício sync',
                'muscleGroup': 'Costas',
              },
            ],
            'history': [
              {
                'sheetId': 'sync-sheet',
                'sheetName': 'Ficha sync',
                'completedAt': '2026-10-31T08:00:00.000',
                'durationSeconds': 2400,
                'exercises': [],
              },
            ],
          },
          'nutrition': {
            'profile': {'name': 'Sync Test'},
            'measurements': [
              {'day': '2026-10-31', 'weightKg': 80.0},
            ],
            'waterByDay': {'2026-10-31': 2000},
            'recipes': [
              {'id': 'sync-recipe', 'name': 'Receita sync'},
            ],
            'hiddenDefaultRecipeIds': [],
            'plannedMeals': [
              {
                'day': '2026-10-31',
                'slot': 'lunch',
                'recipeId': 'sync-recipe',
                'portions': 1,
                'note': '',
              },
            ],
            'checkedShoppingItems': {},
            'ingredientPrices': {},
            'customIngredients': [
              {'name': 'Ingrediente sync'},
            ],
          },
        });

        final uploaded = await NormalizedDataProjector().sync();
        expect(uploaded, isTrue);

        expect(local.read('workouts'), isNotEmpty);

        // Simulate a fresh device: no local data and no sync index.
        await local.replaceActiveData({});
        await local.setSyncEntityIndex({});

        final restored = await NormalizedDataProjector().sync();
        expect(restored, isTrue);
        expect((local.read('profile') as Map?)?['name'], 'Sync Test');
        final restoredGoal = local.read('goal') as Map?;
        expect(restoredGoal?['weeklyGoalKm'], 25.0);
        expect(restoredGoal?['weeklyTrainingDays'], 5);
        expect(local.read('workouts'), hasLength(1));
        expect(local.read('shoes'), hasLength(1));
        expect((local.read('gym') as Map?)?['sheets'], hasLength(1));
        expect((local.read('nutrition') as Map?)?['recipes'], hasLength(1));

        // Local deletion must become a tombstone and reach a fresh device.
        await local.write('workouts', <dynamic>[]);
        final deleted = await NormalizedDataProjector().sync();
        expect(deleted, isTrue);

        await local.replaceActiveData({});
        await local.setSyncEntityIndex({});
        final afterDelete = await NormalizedDataProjector().sync();
        expect(afterDelete, isTrue);
        expect(local.read('workouts'), isEmpty);
      } finally {
        for (final table in const [
          'workouts',
          'shoes',
          'goals',
          'user_profile',
        ]) {
          for (final row in await _listRows(table)) {
            try {
              await AppwriteService.tables.deleteRow(
                databaseId: AppwriteService.databaseId,
                tableId: table,
                rowId: row.$id,
              );
            } catch (_) {}
          }
        }
        try {
          await auth.logout();
        } catch (_) {}
      }
    },
    skip: runIntegrationTests ? false : integrationSkip,
  );
}

Future<List<Row>> _listRows(String tableId) async {
  try {
    final page = await AppwriteService.tables.listRows(
      databaseId: AppwriteService.databaseId,
      tableId: tableId,
      queries: [Query.limit(100)],
    );
    return page.rows;
  } catch (_) {
    return const [];
  }
}
