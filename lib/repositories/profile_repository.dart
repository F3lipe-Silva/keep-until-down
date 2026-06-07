import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class ProfileRepository {
  static final ProfileRepository _instance = ProfileRepository._internal();
  factory ProfileRepository() => _instance;
  ProfileRepository._internal();

  String _name = 'Alex Rivera';

  String get name => _name;

  Future<File> _getFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/profile.json');
  }

  Future<void> load() async {
    final file = await _getFile();
    if (await file.exists()) {
      final content = await file.readAsString();
      final data = jsonDecode(content) as Map<String, dynamic>;
      _name = data['name'] ?? 'Alex Rivera';
    }
  }

  Future<void> setName(String newName) async {
    _name = newName;
    final file = await _getFile();
    await file.writeAsString(jsonEncode({'name': _name}));
  }
}
