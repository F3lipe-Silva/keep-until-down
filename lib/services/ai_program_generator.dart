import 'dart:convert';
import '../models/gym_workout.dart';
import '../models/training_plan.dart';
import '../models/activity_modality.dart';
import '../repositories/gym_repository.dart';
import 'ai_chat_client.dart';

/// Represents a single gym exercise block within a generated program.
class GymInterval {
  final String exercise;
  final String muscleGroup;
  final String equipment;
  final int? restSec;
  final List<IntervalSet> sets;

  GymInterval({
    required this.exercise,
    required this.muscleGroup,
    required this.equipment,
    this.restSec,
    required this.sets,
  });
}

/// A set within a gym interval.
class IntervalSet {
  final int reps;
  final double weight;
  final int restSec;

  IntervalSet({required this.reps, required this.weight, this.restSec = 60});
}

/// Extends WorkoutSession with gym-specific intervals.
class GymWorkoutSession extends WorkoutSession {
  final List<GymInterval> gymIntervals;

  GymWorkoutSession({required super.title, required this.gymIntervals})
    : super(intervals: const [], modality: ActivityModality.gym);
}

/// Generates personalized training programs based on user goal, level,
/// and equipment availability. Uses the same 9router LLM endpoint.
class AiProgramGenerator {
  final AiChatClient _client;

  AiProgramGenerator({AiChatClient? client})
    : _client = client ?? AiChatClient();

  /// Builds a full TrainingPlan from a user objective.
  /// [goal] one of: 'hipertrofia', 'forca', 'perda de peso', 'resistencia'
  /// [level] one of: 'Iniciante', 'Intermediário', 'Avançado'
  /// [equipment] e.g. ['Barra', 'Halteres']
  /// [weeks] duration in weeks
  /// [daysPerWeek] training days per week (3-6)
  Future<TrainingPlan?> generateProgram({
    required String goal,
    required String level,
    required List<String> equipment,
    int weeks = 4,
    int daysPerWeek = 3,
  }) async {
    final prompt = _buildProgramPrompt(
      goal: goal,
      level: level,
      equipment: equipment,
      weeks: weeks,
      daysPerWeek: daysPerWeek,
    );

    try {
      final content = await _client.complete(
        systemPrompt: _systemPrompt(),
        userPrompt: prompt,
        maxTokens: 8000,
        temperature: 0.5,
      );
      if (content == null) {
        return _buildOfflineProgram(
          goal: goal,
          level: level,
          equipment: equipment,
          weeks: weeks,
          daysPerWeek: daysPerWeek,
        );
      }
      final parsed = _parseProgramJson(content);
      if (parsed != null) return parsed;

      final cleaned = _stripMarkdownFences(content);
      return _parseProgramJson(cleaned) ??
          _buildOfflineProgram(
            goal: goal,
            level: level,
            equipment: equipment,
            weeks: weeks,
            daysPerWeek: daysPerWeek,
          );
    } catch (_) {
      return _buildOfflineProgram(
        goal: goal,
        level: level,
        equipment: equipment,
        weeks: weeks,
        daysPerWeek: daysPerWeek,
      );
    }
  }

  String _systemPrompt() {
    return 'Você é um personal trainer online certificado (NASM-CPT, CSCS) com 12 anos de experiência. '
        'Cria programas de treino personalizados baseados em objetivos, nível e equipamentos. '
        'Retorne APENAS JSON válido e COMPACTO (sem indentação, sem quebras de linha extras), '
        'sem markdown, sem explicações.';
  }

  String _buildProgramPrompt({
    required String goal,
    required String level,
    required List<String> equipment,
    required int weeks,
    required int daysPerWeek,
  }) {
    final equipList = equipment.join(', ');
    final catalog = _catalogForEquipment(equipment);
    final buffer = StringBuffer();
    buffer.writeln('Objetivo: $goal');
    buffer.writeln('Nível: $level');
    buffer.writeln('Equipamentos disponíveis: $equipList');
    buffer.writeln('Duração: $weeks semanas');
    buffer.writeln('Dias por semana: $daysPerWeek');
    buffer.writeln('');
    buffer.writeln('Regras:');
    buffer.writeln('- Hipertrofia: 3-4 séries, 8-12 reps, 60-90s descanso');
    buffer.writeln('- Força: 3-5 séries, 3-6 reps, 2-3 min descanso');
    buffer.writeln('- Perda de peso: superséries, 30-45s descanso, 12-15 reps');
    buffer.writeln('- Resistência: circuitos, 40-60s descanso, 15-20 reps');
    buffer.writeln(
      '- Priorize exercícios existentes no catálogo do aplicativo: ${catalog.map((exercise) => exercise.name).join(', ')}',
    );
    buffer.writeln('');
    buffer.writeln(
      'Retorne JSON no formato EXATO (compacto, uma linha por exercício, sem espaços extras):',
    );
    buffer.writeln(
      '{"title": "nome", "description": "desc", "weeks": [{"weekNumber": 1, "focus": "foco", "workouts": [{"title": "Treino A", "intervals": [{"exercise": "Supino Reto", "muscleGroup": "Peito", "equipment": "Barra", "sets": [{"reps": 10, "weight": 40, "restSec": 90}]}]}]}]}',
    );
    buffer.writeln('');
    buffer.writeln(
      'Nome de exercícios em português. Grupos musculares: Peito, Costas, Pernas, Ombros, Bíceps, Tríceps, Abdômen. Progressão semanal: +2-5kg ou +1-2 reps.',
    );
    buffer.writeln(
      'No máximo $weeks semanas. Não treine o mesmo grupo muscular em dias consecutivos.',
    );
    return buffer.toString();
  }

  /// Parses the LLM JSON response into a TrainingPlan.
  TrainingPlan? _parseProgramJson(String content) {
    final start = content.indexOf('{');
    final end = content.lastIndexOf('}');
    if (start == -1 || end == -1 || end < start) return null;

    final jsonStr = content.substring(start, end + 1);
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;

    final title = data['title'] as String? ?? 'Programa Personalizado IA';
    final description = data['description'] as String? ?? '';
    final weeksData = data['weeks'] as List? ?? [];

    final weeks = <Week>[];
    for (final w in weeksData) {
      final weekNum = (w['weekNumber'] as num?)?.toInt() ?? 1;
      final focus = w['focus'] as String? ?? 'Progressão';
      final workoutsData = w['workouts'] as List? ?? [];

      final workouts = <WorkoutSession>[];
      for (final wd in workoutsData) {
        final intervalsData = wd['intervals'] as List? ?? [];

        final gymIntervals = intervalsData.map((id) {
          return GymInterval(
            exercise: id['exercise'] as String? ?? '',
            muscleGroup: id['muscleGroup'] as String? ?? '',
            equipment: id['equipment'] as String? ?? '',
            restSec: (id['restSec'] as num?)?.toInt(),
            sets: (id['sets'] as List? ?? [])
                .map(
                  (s) => IntervalSet(
                    reps: (s['reps'] as num?)?.toInt() ?? 0,
                    weight: (s['weight'] as num?)?.toDouble() ?? 0.0,
                    restSec: (s['restSec'] as num?)?.toInt() ?? 60,
                  ),
                )
                .toList(),
          );
        }).toList();

        final ws = GymWorkoutSession(
          title: wd['title'] as String? ?? '',
          gymIntervals: gymIntervals,
        );
        workouts.add(ws);
      }
      weeks.add(Week(weekNumber: weekNum, focus: focus, workouts: workouts));
    }

    return TrainingPlan(title: title, description: description, weeks: weeks);
  }

  String _stripMarkdownFences(String s) {
    return s
        .replaceAll(RegExp(r'```[\w]*\n'), '')
        .replaceAll(RegExp(r'\n```'), '');
  }

  TrainingPlan _buildOfflineProgram({
    required String goal,
    required String level,
    required List<String> equipment,
    required int weeks,
    required int daysPerWeek,
  }) {
    final scheme = _schemeForGoal(goal);
    final exercises = _catalogForEquipment(equipment);

    const splits = <List<String>>[
      ['Peito', 'Ombros', 'Tríceps'],
      ['Costas', 'Bíceps'],
      ['Pernas', 'Abdômen'],
    ];

    final generatedWeeks = <Week>[];
    for (var weekIndex = 0; weekIndex < weeks; weekIndex++) {
      final workouts = <WorkoutSession>[];
      for (var dayIndex = 0; dayIndex < daysPerWeek; dayIndex++) {
        final split = splits[dayIndex % splits.length];
        final preferred = exercises
            .where((exercise) => split.contains(exercise.muscleGroup))
            .toList();
        final pool = preferred.length >= 3 ? preferred : exercises;
        final chosen = <GymExercise>[];
        for (
          var offset = 0;
          offset < pool.length && chosen.length < 4;
          offset++
        ) {
          final exercise = pool[(dayIndex + offset) % pool.length];
          if (!chosen.contains(exercise)) chosen.add(exercise);
        }

        final intervals = chosen.map((exercise) {
          final reps = scheme.reps + (weekIndex >= 2 ? 1 : 0);
          return GymInterval(
            exercise: exercise.name,
            muscleGroup: exercise.muscleGroup,
            equipment: exercise.equipment,
            restSec: scheme.restSeconds,
            sets: List.generate(
              scheme.sets,
              (_) => IntervalSet(
                reps: reps,
                weight: 0,
                restSec: scheme.restSeconds,
              ),
            ),
          );
        }).toList();

        workouts.add(
          GymWorkoutSession(
            title: 'Treino ${String.fromCharCode(65 + dayIndex)}',
            gymIntervals: intervals,
          ),
        );
      }
      generatedWeeks.add(
        Week(
          weekNumber: weekIndex + 1,
          focus: weekIndex == 0
              ? 'Adaptação e técnica'
              : 'Progressão controlada',
          workouts: workouts,
        ),
      );
    }

    return TrainingPlan(
      title: 'Programa $level - ${_displayGoal(goal)}',
      description:
          'Plano gerado localmente com base no objetivo e nos equipamentos selecionados.',
      weeks: generatedWeeks,
    );
  }

  _TrainingScheme _schemeForGoal(String goal) {
    switch (goal.toLowerCase()) {
      case 'forca':
      case 'força':
        return const _TrainingScheme(sets: 4, reps: 5, restSeconds: 150);
      case 'perda de peso':
        return const _TrainingScheme(sets: 3, reps: 15, restSeconds: 45);
      case 'resistencia':
      case 'resistência':
        return const _TrainingScheme(sets: 3, reps: 18, restSeconds: 45);
      default:
        return const _TrainingScheme(sets: 4, reps: 10, restSeconds: 75);
    }
  }

  String _displayGoal(String goal) {
    switch (goal.toLowerCase()) {
      case 'forca':
        return 'Força';
      case 'perda de peso':
        return 'Perda de peso';
      case 'resistencia':
        return 'Resistência';
      default:
        return 'Hipertrofia';
    }
  }

  List<GymExercise> _catalogForEquipment(List<String> equipment) {
    final selectedEquipment = equipment
        .map((item) => item.trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toSet();
    final all = GymRepository().getAllExercises();

    final available = all.where((exercise) {
      final equipmentName = exercise.equipment.trim().toLowerCase();
      return equipmentName == 'peso corporal' ||
          equipmentName == 'nenhum' ||
          selectedEquipment.contains(equipmentName);
    }).toList();
    if (available.isNotEmpty) return available;

    final bodyweight = all.where((exercise) {
      final equipmentName = exercise.equipment.trim().toLowerCase();
      return equipmentName == 'peso corporal' || equipmentName == 'nenhum';
    }).toList();
    return bodyweight.isNotEmpty ? bodyweight : all;
  }
}

class _TrainingScheme {
  final int sets;
  final int reps;
  final int restSeconds;

  const _TrainingScheme({
    required this.sets,
    required this.reps,
    required this.restSeconds,
  });
}
