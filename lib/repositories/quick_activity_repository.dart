import '../models/activity_modality.dart';
import '../services/cloud_sync_service.dart';
import '../services/local_storage_service.dart';

/// The three shortcuts are stored inside the active offline/user data scope.
class QuickActivityRepository {
  static const storageKey = 'quickActivityShortcuts';

  static const defaults = <ActivityModality>[
    ActivityModality.run,
    ActivityModality.walk,
    ActivityModality.treadmill,
  ];

  static const available = <ActivityModality>[
    ActivityModality.run,
    ActivityModality.walk,
    ActivityModality.treadmill,
    ActivityModality.stationaryBike,
    ActivityModality.jumpRope,
    ActivityModality.plank,
  ];

  Future<List<ActivityModality>> load() async {
    final storage = LocalStorageService();
    await storage.initialize();
    final stored = storage.read(storageKey);
    if (stored is! List || stored.length != 3) return List.of(defaults);
    final choices = <ActivityModality>[];
    for (final value in stored) {
      if (value is! String) return List.of(defaults);
      final modality = available
          .where((item) => item.name == value)
          .firstOrNull;
      if (modality == null || choices.contains(modality)) {
        return List.of(defaults);
      }
      choices.add(modality);
    }
    return choices;
  }

  Future<void> save(List<ActivityModality> shortcuts) async {
    if (shortcuts.length != 3 ||
        shortcuts.toSet().length != 3 ||
        shortcuts.any((item) => !available.contains(item))) {
      throw ArgumentError('Selecione três atividades diferentes.');
    }
    await LocalStorageService().write(
      storageKey,
      shortcuts.map((item) => item.name).toList(),
    );
    CloudSyncService().scheduleSync();
  }
}
