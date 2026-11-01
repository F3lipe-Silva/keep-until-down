// ignore_for_file: deprecated_member_use
import '../models/workout.dart';
import '../models/activity_modality.dart';
import 'workout_repository.dart';
import 'daily_challenge_repository.dart';
import '../services/local_storage_service.dart';

class LevelInfo {
  final int level;
  final int currentLevelXP;
  final int nextLevelXP;
  final double progress; // 0.0 to 1.0
  final String title;

  LevelInfo({
    required this.level,
    required this.currentLevelXP,
    required this.nextLevelXP,
    required this.progress,
    required this.title,
  });
}

class ProfileRepository {
  static final ProfileRepository _instance = ProfileRepository._internal();
  factory ProfileRepository() => _instance;
  ProfileRepository._internal();

  String _name = 'Alex Rivera';
  String? _selectedTitle;
  String? _photoPath;

  String get name => _name;
  String? get selectedTitle => _selectedTitle;
  String? get photoPath => _photoPath;

  Future<void> load() async {
    final local = LocalStorageService();
    await local.initialize();
    final value = local.read('profile');
    if (value is Map) {
      final data = Map<String, dynamic>.from(value);
      _name = data['name'] as String? ?? 'Alex Rivera';
      _selectedTitle = data['selectedTitle'] as String?;
      _photoPath = data['photoPath'] as String? ?? data['avatarPath'] as String?;
    } else {
      await _persist(markDirty: false);
    }
  }

  Future<void> setName(String newName) async {
    _name = newName;
    await _persist();
  }

  Future<void> setSelectedTitle(String? newTitle) async {
    _selectedTitle = newTitle;
    await _persist();
  }

  Future<void> setPhotoPath(String? newPath) async {
    _photoPath = newPath;
    await _persist();
  }

  Future<void> _persist({bool markDirty = true}) async {
    await LocalStorageService().write('profile', {
      'name': _name,
      'selectedTitle': _selectedTitle,
      'photoPath': _photoPath,
      'avatarPath': _photoPath,
    }, markDirty: markDirty);
  }

  // --- XP & Level System ---

  static int calculateWorkoutXP(Workout workout) {
    int xp = 100; // Base XP

    // 1. Duration bonus (1 XP per minute of activity)
    xp += workout.totalSeconds ~/ 60;

    // 2. Gym sets bonus (10 XP per set completed)
    if (workout.modality == ActivityModality.gym) {
      xp += (workout.intervalsCompleted ?? 0) * 10;
    }
    // 3. Cardio distance bonus (100 XP per km)
    else if (workout.distance != null && workout.distance! > 0) {
      xp += (workout.distance! * 100).round();
    }
    // 4. Cardio intervals bonus (20 XP per interval)
    if (workout.modality == ActivityModality.jumpRope ||
        workout.modality == ActivityModality.plank ||
        workout.modality == ActivityModality.pushUp) {
      xp += (workout.intervalsCompleted ?? 0) * 20;
    }

    return xp;
  }

  int get totalXP {
    int xp = 0;
    final workouts = WorkoutRepository().workouts;
    for (var w in workouts) {
      xp += calculateWorkoutXP(w);
    }

    // Add Daily Challenge bonus XP deterministically
    final uniqueDays = <String>{};
    for (var w in workouts) {
      final dateKey = '${w.date.year}-${w.date.month}-${w.date.day}';
      if (!uniqueDays.contains(dateKey)) {
        uniqueDays.add(dateKey);
        if (DailyChallengeRepository().isChallengeCompletedForDate(
          w.date,
          workouts,
        )) {
          final challenge = DailyChallengeRepository().getChallengeForDate(
            w.date,
          );
          xp += challenge.bonusXP;
        }
      }
    }
    return xp;
  }

  static int calculateLevelForXP(int xp) {
    int level = 1;
    int xpNeededForNext = 1000;
    int accumulatedXP = 0;

    while (xp >= accumulatedXP + xpNeededForNext) {
      accumulatedXP += xpNeededForNext;
      level++;
      xpNeededForNext = 1000 + (level - 1) * 500;
    }
    return level;
  }

  LevelInfo get levelInfo {
    final int xp = totalXP;
    int level = 1;
    int xpNeededForNext = 1000;
    int accumulatedXP = 0;

    while (xp >= accumulatedXP + xpNeededForNext) {
      accumulatedXP += xpNeededForNext;
      level++;
      xpNeededForNext = 1000 + (level - 1) * 500;
    }

    int currentLevelXP = xp - accumulatedXP;
    double progress = xpNeededForNext > 0
        ? currentLevelXP / xpNeededForNext
        : 0.0;

    // Dynamic title based on level
    String title;
    if (level < 3) {
      title = 'CORREDOR INICIANTE';
    } else if (level < 6) {
      title = 'ATLETA AMADOR';
    } else if (level < 10) {
      title = 'CORREDOR DE ELITE';
    } else if (level < 15) {
      title = 'MESTRE DO CORE';
    } else if (level < 20) {
      title = 'CAMPEÃO ISOMÉTRICO';
    } else {
      title = 'LENDA STRIDE';
    }

    return LevelInfo(
      level: level,
      currentLevelXP: currentLevelXP,
      nextLevelXP: xpNeededForNext,
      progress: progress,
      title: title,
    );
  }
}
