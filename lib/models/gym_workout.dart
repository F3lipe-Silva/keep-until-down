class GymExercise {
  final String id;
  final String name;
  final String muscleGroup;
  final bool isCustom;
  final String? description;
  final String type; // 'gym' or 'calisthenics'
  final String difficulty; // 'Iniciante', 'Intermediário', 'Avançado', 'Geral'
  final String equipment; // 'Barra', 'Halteres', 'Nenhum', etc.
  final String? imageUrl;

  GymExercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    this.isCustom = false,
    this.description,
    this.type = 'gym',
    this.difficulty = 'Geral',
    this.equipment = 'Nenhum',
    this.imageUrl,
  });

  String? get effectiveImageUrl {
    if (imageUrl != null && imageUrl!.isNotEmpty) return imageUrl;
    if (id.startsWith('def_')) {
      return 'assets/exercises/$id.jpg';
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'muscleGroup': muscleGroup,
    'isCustom': isCustom,
    'description': description,
    'type': type,
    'difficulty': difficulty,
    'equipment': equipment,
    if (imageUrl != null) 'imageUrl': imageUrl,
  };

  factory GymExercise.fromJson(Map<String, dynamic> json) => GymExercise(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
    muscleGroup: (json['muscleGroup'] as String?) ?? '',
    isCustom: json['isCustom'] ?? false,
    description: json['description'] as String?,
    type: (json['type'] as String?) ?? 'gym',
    difficulty: (json['difficulty'] as String?) ?? 'Geral',
    equipment: (json['equipment'] as String?) ?? 'Nenhum',
    imageUrl: json['imageUrl'] as String?,
  );
}

class GymSet {
  int reps;
  double weight;
  bool isCompleted;

  GymSet({required this.reps, required this.weight, this.isCompleted = false});

  Map<String, dynamic> toJson() => {
    'reps': reps,
    'weight': weight,
    'isCompleted': isCompleted,
  };

  factory GymSet.fromJson(Map<String, dynamic> json) => GymSet(
    reps: json['reps'],
    weight: json['weight']?.toDouble() ?? 0.0,
    isCompleted: json['isCompleted'] ?? false,
  );
}

class GymWorkoutExercise {
  final GymExercise exercise;
  final List<GymSet> sets;

  GymWorkoutExercise({required this.exercise, required this.sets});

  Map<String, dynamic> toJson() => {
    'exercise': exercise.toJson(),
    'sets': sets.map((s) => s.toJson()).toList(),
  };

  factory GymWorkoutExercise.fromJson(Map<String, dynamic> json) =>
      GymWorkoutExercise(
        exercise: GymExercise.fromJson(json['exercise']),
        sets: (json['sets'] as List).map((s) => GymSet.fromJson(s)).toList(),
      );
}

class GymWorkoutSheet {
  final String id;
  final String name;
  final List<GymWorkoutExercise> exercises;
  final DateTime? lastCompleted;
  final int restBetweenSets;
  final int restBetweenExercises;

  GymWorkoutSheet({
    required this.id,
    required this.name,
    required this.exercises,
    this.lastCompleted,
    this.restBetweenSets = 60,
    this.restBetweenExercises = 120,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'exercises': exercises.map((e) => e.toJson()).toList(),
    'lastCompleted': lastCompleted?.toIso8601String(),
    'restBetweenSets': restBetweenSets,
    'restBetweenExercises': restBetweenExercises,
  };

  factory GymWorkoutSheet.fromJson(Map<String, dynamic> json) =>
      GymWorkoutSheet(
        id: json['id'],
        name: json['name'],
        exercises: (json['exercises'] as List)
            .map((e) => GymWorkoutExercise.fromJson(e))
            .toList(),
        lastCompleted: json['lastCompleted'] != null
            ? DateTime.parse(json['lastCompleted'])
            : null,
        restBetweenSets: json['restBetweenSets'] ?? 60,
        restBetweenExercises: json['restBetweenExercises'] ?? 120,
      );
}
