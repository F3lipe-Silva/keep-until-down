import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/training_plan.dart';
import '../models/activity_modality.dart';

/// Represents a single gym exercise block within a generated program.
class GymInterval {
  final String exercise;
  final String muscleGroup;
  final String equipment;
  final String? restSec;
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

  GymWorkoutSession({
    required String title,
    required this.gymIntervals,
  })  : super(
          title: title,
          intervals: [],
          modality: ActivityModality.gym,
        );
}

/// Generates personalized training programs based on user goal, level,
/// and equipment availability. Uses the same 9router LLM endpoint.
class AiProgramGenerator {
  static const String _baseUrl = 'https://9router.nozdog.xyz/v1';
  static const String _bearerToken = 'sk-881e18e699d516da-kmr2us-db548bec';
  static const String _model = 'Combo-free';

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
      final resp = await http.post(
        Uri.parse('$_baseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_bearerToken',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {'role': 'system', 'content': _systemPrompt()},
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 8000,
          'temperature': 0.5,
        }),
      );

      if (resp.statusCode != 200) return null;
      final rawBody = utf8.decode(resp.bodyBytes);
      final body = _extractJsonFromSse(rawBody);
      if (body == null) return null;
      final msg = (body['choices'] as List).first['message'] as Map<String, dynamic>;
      final content = (msg['content'] as String).trim();

      final parsed = _parseProgramJson(content);
      if (parsed != null) return parsed;

      final cleaned = _stripMarkdownFences(content);
      return _parseProgramJson(cleaned);
    } catch (_) {
      return null;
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
    buffer.writeln('');
    buffer.writeln('Retorne JSON no formato EXATO (compacto, uma linha por exercício, sem espaços extras):');
    buffer.writeln('{"title": "nome", "description": "desc", "weeks": [{"weekNumber": 1, "focus": "foco", "workouts": [{"title": "Treino A", "intervals": [{"exercise": "Supino Reto", "muscleGroup": "Peito", "equipment": "Barra", "sets": [{"reps": 10, "weight": 40, "restSec": 90}]}]}]}]}');
    buffer.writeln('');
    buffer.writeln('Nome de exercícios em português. Grupos musculares: Peito, Costas, Pernas, Ombros, Braços, Abdômen. Progressão semanal: +2-5kg ou +1-2 reps.');
    buffer.writeln('No máximo $weeks semanas. Não treine o mesmo grupo muscular em dias consecutivos.');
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
            restSec: id['restSec'] as String?,
            sets: (id['sets'] as List? ?? []).map((s) => IntervalSet(
                  reps: (s['reps'] as num?)?.toInt() ?? 0,
                  weight: (s['weight'] as num?)?.toDouble() ?? 0.0,
                  restSec: (s['restSec'] as num?)?.toInt() ?? 60,
                )).toList(),
          );
        }).toList();

        final ws = GymWorkoutSession(
          title: wd['title'] as String? ?? '',
          gymIntervals: gymIntervals,
        );
        workouts.add(ws);
      }
      weeks.add(Week(
        weekNumber: weekNum,
        focus: focus,
        workouts: workouts,
      ));
    }

    return TrainingPlan(
      title: title,
      description: description,
      weeks: weeks,
    );
  }

  String _stripMarkdownFences(String s) {
    return s.replaceAll(RegExp(r'```[\w]*\n'), '').replaceAll(RegExp(r'\n```'), '');
  }

  /// Extracts JSON from SSE/stream response.
  /// The 9router endpoint returns a response like:
  ///   \n\n\n{json}\ndata: [DONE]\n
  /// This helper finds the line that contains valid JSON and parses it.
  Map<String, dynamic>? _extractJsonFromSse(String body) {
    for (final line in body.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      if (trimmed.startsWith('data:')) {
        final jsonStr = trimmed.substring(5).trim();
        if (jsonStr.contains('[DONE]')) continue;
        try {
          return jsonDecode(jsonStr) as Map<String, dynamic>;
        } catch (_) {
          continue;
        }
      }
      if (trimmed.startsWith('{')) {
        try {
          return jsonDecode(trimmed) as Map<String, dynamic>;
        } catch (_) {
          continue;
        }
      }
    }
    try {
      final cleanBody = body.trim();
      final braceEnd = cleanBody.lastIndexOf('}');
      if (braceEnd > 0 && cleanBody.startsWith('{')) {
        return jsonDecode(cleanBody.substring(0, braceEnd + 1)) as Map<String, dynamic>;
      }
      return jsonDecode(cleanBody) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
