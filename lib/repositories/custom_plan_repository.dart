// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import '../models/training_plan.dart';
import '../models/workout_interval.dart';
import '../models/activity_modality.dart';
import '../services/appwrite_service.dart';

class CustomPlanRepository {
  static final CustomPlanRepository _instance = CustomPlanRepository._internal();
  factory CustomPlanRepository() => _instance;
  CustomPlanRepository._internal();

  final List<WorkoutSession> _customWorkouts = [];
  final List<String> _docIds = [];

  static const String _collection = 'custom_workouts';

  List<WorkoutSession> get customWorkouts => List.unmodifiable(_customWorkouts);

  Future<void> loadCustomWorkouts() async {
    try {
      final res = await AppwriteService.database.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
      );
      _customWorkouts.clear();
      _docIds.clear();
      for (final doc in res.documents) {
        _customWorkouts.add(_sessionFromDoc(doc));
        _docIds.add(doc.$id);
      }
    } catch (_) {
      // Offline: keep current in-memory state.
    }
  }

  Future<void> addCustomWorkout(WorkoutSession workout) async {
    _customWorkouts.add(workout);
    try {
      final doc = await AppwriteService.database.createDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: ID.unique(),
        data: _sessionToData(workout),
      );
      _docIds.add(doc.$id);
    } catch (_) {
      _docIds.add(ID.unique());
    }
  }

  Future<void> removeCustomWorkout(int index) async {
    if (index < 0 || index >= _customWorkouts.length) return;
    _customWorkouts.removeAt(index);
    final docId = _docIds.removeAt(index);
    try {
      await AppwriteService.database.deleteDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: docId,
      );
    } catch (_) {}
  }

  Future<void> updateCustomWorkout(int index, WorkoutSession workout) async {
    if (index < 0 || index >= _customWorkouts.length) return;
    _customWorkouts[index] = workout;
    final docId = _docIds[index];
    try {
      await AppwriteService.database.updateDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: docId,
        data: _sessionToData(workout),
      );
    } catch (_) {}
  }

  Map<String, dynamic> _sessionToData(WorkoutSession w) => {
        'title': w.title,
        'modality': w.modality.name,
        'intervals': jsonEncode(w.intervals.map((i) => {
              'type': i.type.name,
              'durationSeconds': i.durationSeconds,
              'distanceKm': i.distanceKm,
              'repetitions': i.repetitions,
            }).toList()),
      };

  WorkoutSession _sessionFromDoc(Document doc) {
    final d = doc.data;
    final intervals = (jsonDecode(d['intervals']) as List)
        .map((i) => WorkoutInterval(
              type: ActivityType.values.firstWhere(
                (e) => e.name == (i['type'] as String),
                orElse: () => ActivityType.run,
              ),
              durationSeconds: i['durationSeconds'] as int?,
              distanceKm: i['distanceKm'] != null
                  ? (i['distanceKm'] as num).toDouble()
                  : null,
              repetitions: i['repetitions'] as int?,
            ))
        .toList();
    return WorkoutSession(
      title: d['title'],
      modality: ActivityModality.values.firstWhere(
        (e) => e.name == (d['modality'] ?? 'run'),
        orElse: () => ActivityModality.run,
      ),
      intervals: intervals,
    );
  }
}
