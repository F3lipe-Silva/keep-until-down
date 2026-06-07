import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/shoe.dart';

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

  Future<File> _getFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/shoes.json');
  }

  Future<void> loadShoes() async {
    final file = await _getFile();
    if (await file.exists()) {
      final content = await file.readAsString();
      final List<dynamic> jsonData = jsonDecode(content);
      _shoes.clear();
      _shoes.addAll(jsonData.map((item) => Shoe.fromJson(item)).toList());
    }
  }

  Future<void> addShoe(Shoe shoe) async {
    // If it's the first shoe, make it active
    if (_shoes.isEmpty) {
      shoe.isActive = true;
    }
    _shoes.add(shoe);
    await _saveShoes();
  }

  Future<void> removeShoe(String id) async {
    _shoes.removeWhere((s) => s.id == id);
    // If we removed the active shoe, make the first one active if list not empty
    if (activeShoe == null && _shoes.isNotEmpty) {
      _shoes.first.isActive = true;
    }
    await _saveShoes();
  }

  Future<void> setActiveShoe(String id) async {
    for (var s in _shoes) {
      s.isActive = (s.id == id);
    }
    await _saveShoes();
  }

  Future<void> addMileageToActiveShoe(double km) async {
    final active = activeShoe;
    if (active != null) {
      active.mileageKm += km;
      await _saveShoes();
    }
  }

  Future<void> _saveShoes() async {
    final file = await _getFile();
    final jsonData = jsonEncode(_shoes.map((s) => s.toJson()).toList());
    await file.writeAsString(jsonData);
  }
}
