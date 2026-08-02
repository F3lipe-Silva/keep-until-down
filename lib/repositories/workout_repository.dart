// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import '../models/workout.dart';
import '../models/activity_modality.dart';
import '../services/appwrite_service.dart';

class WorkoutRepository {
  static final WorkoutRepository _instance = WorkoutRepository._internal();
  factory WorkoutRepository() => _instance;
  WorkoutRepository._internal();

  final List<Workout> _workouts = [];
  final Map<String, Workout> _byDocId = {};

  static const String _collection = 'workouts';

  List<Workout> get workouts => List.unmodifiable(_workouts);

  Future<void> loadWorkouts() async {
    try {
      final res = await AppwriteService.database.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        queries: [Query.orderDesc('date')],
      );
      _workouts.clear();
      _byDocId.clear();
      for (final doc in res.documents) {
        final workout = _workoutFromDoc(doc);
        _workouts.add(workout);
        _byDocId[doc.$id] = workout;
      }
    } catch (_) {
      // Offline: keep current in-memory state.
    }
  }

  Future<void> addWorkout(Workout workout) async {
    _workouts.insert(0, workout);
    try {
      final doc = await AppwriteService.database.createDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        documentId: ID.unique(),
        data: _workoutToData(workout),
      );
      _byDocId[doc.$id] = workout;
    } catch (_) {
      // Offline: keep in-memory so the session stays usable.
    }
  }

  Future<void> removeWorkoutsByTitlePrefix(String prefix) async {
    final toRemove = _byDocId.entries
        .where((e) => e.value.title.startsWith(prefix))
        .toList();
    _workouts.removeWhere((w) => w.title.startsWith(prefix));
    for (final entry in toRemove) {
      _byDocId.remove(entry.key);
      try {
        await AppwriteService.database.deleteDocument(
          databaseId: AppwriteService.databaseId,
          collectionId: _collection,
          documentId: entry.key,
        );
      } catch (_) {}
    }
  }

  Future<void> clearAllWorkouts() async {
    _workouts.clear();
    _byDocId.clear();
    try {
      final res = await AppwriteService.database.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: _collection,
        queries: [Query.limit(5000)],
      );
      for (final doc in res.documents) {
        await AppwriteService.database.deleteDocument(
          databaseId: AppwriteService.databaseId,
          collectionId: _collection,
          documentId: doc.$id,
        );
      }
    } catch (_) {}
  }

  Map<String, dynamic> _workoutToData(Workout w) => {
        'title': w.title,
        'date': w.date.toIso8601String(),
        'totalSeconds': w.totalSeconds,
        'intervalsCompleted': w.intervalsCompleted,
        'totalIntervals': w.totalIntervals,
        'distance': w.distance,
        'path': jsonEncode(w.path),
        'splits': jsonEncode(w.splits),
        'modality': w.modality.name,
        'gymExerciseNames':
            w.gymExerciseNames != null ? jsonEncode(w.gymExerciseNames) : null,
        'gymExerciseDetails': w.gymExerciseDetails != null
            ? jsonEncode(w.gymExerciseDetails)
            : null,
      };

  Workout _workoutFromDoc(Document doc) {
    final d = doc.data;
    final path = d['path'] != null
        ? (jsonDecode(d['path']) as List)
            .map((e) => Map<String, double>.from(e as Map))
            .toList()
        : const <Map<String, double>>[];
    final splits = d['splits'] != null
        ? (jsonDecode(d['splits']) as List).map((e) => (e as num).toDouble()).toList()
        : const <double>[];
    return Workout(
      title: d['title'],
      date: DateTime.parse(d['date']),
      totalSeconds: d['totalSeconds'],
      intervalsCompleted: d['intervalsCompleted'],
      totalIntervals: d['totalIntervals'],
      distance: d['distance']?.toDouble(),
      path: path,
      splits: splits,
      modality: d['modality'] != null
          ? ActivityModality.values.firstWhere(
              (e) => e.name == d['modality'],
              orElse: () => ActivityModality.run,
            )
          : ActivityModality.run,
      gymExerciseNames: d['gymExerciseNames'] != null
          ? (jsonDecode(d['gymExerciseNames']) as List).cast<String>()
          : null,
      gymExerciseDetails: d['gymExerciseDetails'] != null
          ? (jsonDecode(d['gymExerciseDetails']) as List)
              .cast<Map<String, dynamic>>()
          : null,
    );
  }
}
