import '../models/shoe.dart';
import '../services/cloud_sync_service.dart';
import '../services/local_storage_service.dart';

class ShoeRepository {
  static final ShoeRepository _instance = ShoeRepository._internal();
  factory ShoeRepository() => _instance;
  ShoeRepository._internal();

  final List<Shoe> _shoes = [];

  List<Shoe> get shoes => List.unmodifiable(_shoes);

  Shoe? get activeShoe {
    try {
      return _shoes.firstWhere((s) => s.isActive);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadShoes() async {
    final local = LocalStorageService();
    await local.initialize();
    final value = local.read('shoes');
    _shoes.clear();
    if (value is List) {
      for (final item in value) {
        if (item is Map) {
          _shoes.add(Shoe.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    } else {
      await _persist(markDirty: false);
    }
  }

  Future<void> addShoe(Shoe shoe) async {
    if (_shoes.isEmpty) {
      shoe.isActive = true;
    }
    _shoes.add(shoe);
    await _persist();
  }

  Future<void> removeShoe(String id) async {
    _shoes.removeWhere((s) => s.id == id);
    if (activeShoe == null && _shoes.isNotEmpty) {
      _shoes.first.isActive = true;
    }
    await _persist();
  }

  Future<void> setActiveShoe(String id) async {
    for (var s in _shoes) {
      s.isActive = (s.id == id);
    }
    await _persist();
  }

  Future<void> addMileageToActiveShoe(double km) async {
    final active = activeShoe;
    if (active != null) {
      active.mileageKm += km;
      await _persist();
    }
  }

  Future<void> _persist({bool markDirty = true}) async {
    await LocalStorageService().write(
      'shoes',
      _shoes.map((shoe) => shoe.toJson()).toList(),
      markDirty: markDirty,
    );
    if (markDirty) CloudSyncService().scheduleSync();
  }
}
