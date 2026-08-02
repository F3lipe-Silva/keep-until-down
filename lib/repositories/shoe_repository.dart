// ignore_for_file: deprecated_member_use
import 'package:appwrite/models.dart';
import '../models/shoe.dart';
import '../services/appwrite_service.dart';

class ShoeRepository {
  static final ShoeRepository _instance = ShoeRepository._internal();
  factory ShoeRepository() => _instance;
  ShoeRepository._internal();

  final List<Shoe> _shoes = [];

  static const String _collection = 'shoes';

  List<Shoe> get shoes => List.unmodifiable(_shoes);

  Shoe? get activeShoe {
    try {
      return _shoes.firstWhere((s) => s.isActive);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadShoes() async {
    try {
      final res = await AppwriteService.database.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
      );
      _shoes.clear();
      _shoes.addAll(res.documents.map((doc) => _shoeFromDoc(doc)));
    } catch (_) {
      // Offline: keep current in-memory state.
    }
  }

  Future<void> addShoe(Shoe shoe) async {
    if (_shoes.isEmpty) {
      shoe.isActive = true;
    }
    _shoes.add(shoe);
    try {
      await AppwriteService.database.createDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: shoe.id,
        data: _shoeToData(shoe),
      );
    } catch (_) {}
  }

  Future<void> removeShoe(String id) async {
    _shoes.removeWhere((s) => s.id == id);
    if (activeShoe == null && _shoes.isNotEmpty) {
      _shoes.first.isActive = true;
      await _updateDoc(_shoes.first);
    }
    try {
      await AppwriteService.database.deleteDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: id,
      );
    } catch (_) {}
  }

  Future<void> setActiveShoe(String id) async {
    for (var s in _shoes) {
      s.isActive = (s.id == id);
      await _updateDoc(s);
    }
  }

  Future<void> addMileageToActiveShoe(double km) async {
    final active = activeShoe;
    if (active != null) {
      active.mileageKm += km;
      await _updateDoc(active);
    }
  }

  Future<void> _updateDoc(Shoe shoe) async {
    try {
      await AppwriteService.database.updateDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: shoe.id,
        data: _shoeToData(shoe),
      );
    } catch (_) {}
  }

  Map<String, dynamic> _shoeToData(Shoe s) => {
        'name': s.name,
        'brand': s.brand,
        'mileageKm': s.mileageKm,
        'maxMileageKm': s.maxMileageKm,
        'isActive': s.isActive,
      };

  Shoe _shoeFromDoc(Document doc) {
    final d = doc.data;
    return Shoe(
      id: doc.$id,
      name: d['name'],
      brand: d['brand'],
      mileageKm: (d['mileageKm'] as num).toDouble(),
      maxMileageKm: (d['maxMileageKm'] as num).toDouble(),
      isActive: d['isActive'] ?? false,
    );
  }
}
