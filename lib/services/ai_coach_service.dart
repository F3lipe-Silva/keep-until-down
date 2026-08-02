import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/gym_workout.dart';
import '../repositories/gym_repository.dart';

/// AI Coach service — wraps the 9router proxy for chat completions
/// and applies expert-level strength-progression logic on top.
///
/// The endpoint is OpenAI-compatible:
///   base     https://9router.nozdog.xyz/v1
///   route    POST /chat/completions
///   bearer   sk-881e18e699d516da-kmr2us-db548bec
///   model    "Combo-free"
///
/// Expert persona: a seasoned, evidence-based strength coach who
/// prescribes progressive overload, deloads, and technique cues.
class AiCoachService {
  static const String _baseUrl = 'https://9router.nozdog.xyz/v1';
  static const String _bearerToken = 'sk-881e18e699d516da-kmr2us-db548bec';
  static const String _model = 'Combo-free';

  final GymRepository _repo;

  AiCoachService([GymRepository? repo]) : _repo = repo ?? GymRepository() {
    _repo.loadHistory();
  }

  /// Builds a concise context string from the user's training history
  /// focused on the requested exercise name.
  /// Public wrapper to build history context for an exercise.
  String getHistoryForExercise(String exerciseName) => _buildHistoryContext(exerciseName);

  String _buildHistoryContext(String exerciseName) {
    final history = _repo.getHistoryForExercise(exerciseName);
    if (history.isEmpty) return 'Nenhum histórico anterior deste exercício.';

    // Keep only the last 4 sessions for context window limits.
    final recent = history.length <= 4 ? history : history.sublist(history.length - 4);
    final buffer = StringBuffer();
    for (final sess in recent) {
      final exData = sess.exercises.firstWhere(
        (e) => e.exerciseName == exerciseName,
        orElse: () => throw Exception('exercise not found in session'),
      );
      final completedSets = exData.sets.where((s) => s.isCompleted).toList();
      if (completedSets.isEmpty) continue;

      final heaviest = completedSets.map((s) => s.weight).reduce((a, b) => a > b ? a : b);
      buffer.writeln(
        '- ${_formatDate(sess.completedAt)}: '
        '${completedSets.length} séries completas, '
        'pico ${heaviest.toStringAsFixed(1)}kg x ${_repsAtWeight(completedSets, heaviest)}, '
        'última ${completedSets.last.weight.toStringAsFixed(1)}kg x ${completedSets.last.reps} reps.',
      );
    }

    return buffer.isEmpty
        ? 'Nenhum histórico anterior deste exercício.'
        : buffer.toString();
  }

  int _repsAtWeight(List<GymSet> sets, double weight) {
    for (final s in sets) {
      if ((s.weight - weight).abs() < 0.05) return s.reps;
    }
    return sets.last.reps;
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year}';
  }

  /// Calls the LLM with a system persona of an expert coach and asks
  /// for a concise progression recommendation for a specific exercise.
  ///
  /// [exerciseName]   name of the exercise currently being trained
  /// [muscleGroup]    muscle group (Peito, Costas, etc.)
  /// [equipment]      equipment used (Barra, Halteres, Peso Corporal, etc.)
  /// [difficulty]     difficulty level ('Iniciante', 'Intermediário', etc.)
  /// [currentSets]    completed sets from today's session
  /// [targetReps]     rep-range goal for the exercise (e.g. "8-12" for hypertrophy)
  ///
  /// Returns a human-readable tip string, or null on failure.
  Future<String?> getProgressionAdvice({
    required String exerciseName,
    required String muscleGroup,
    required String equipment,
    required String difficulty,
    required List<GymSet> currentSets,
    required String targetReps,
  }) async {
    final historyCtx = _buildHistoryContext(exerciseName);
    final currentCtx = _formatCurrentSession(currentSets);

    final system = _systemPrompt();
    final user = _userPrompt(
      exerciseName: exerciseName,
      muscleGroup: muscleGroup,
      equipment: equipment,
      difficulty: difficulty,
      targetReps: targetReps,
      historyContext: historyCtx,
      currentContext: currentCtx,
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
            {'role': 'system', 'content': system},
            {'role': 'user', 'content': user},
          ],
          'max_tokens': 220,
          'temperature': 0.4,
        }),
      );

      if (resp.statusCode != 200) return null;
      final body = _extractJsonFromSse(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final msg = (body['choices'] as List).first['message'] as Map<String, dynamic>;
      final advice = (msg['content'] as String).trim();

      return advice.split('\n').takeWhile((l) => l.trim().isNotEmpty).join('\n');
    } catch (_) {
      return null;
    }
  }

  /// Generic raw LLM call — used by the post-workout summary which
  /// builds its own custom prompt.
  Future<String?> getRawAdvice(String prompt) async {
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
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 320,
          'temperature': 0.4,
        }),
      );

      if (resp.statusCode != 200) return null;
      final body = _extractJsonFromSse(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final msg = (body['choices'] as List).first['message'] as Map<String, dynamic>;
      return (msg['content'] as String).trim();
    } catch (_) {
      return null;
    }
  }

  String _systemPrompt() => '''
Você é um personal trainer online certificado (NASM-CES, CSCS) com 12 anos de experiência. Sempre fornece conselhos práticos, baseados em evidências, sobre programação de força — progressive overload, deload, TUT, frequência e técnica. Responda diretamente, no máximo 3 linhas, texto puro sem markdown ou emojis.''';

  String _userPrompt({
    required String exerciseName,
    required String muscleGroup,
    required String equipment,
    required String difficulty,
    required String targetReps,
    required String historyContext,
    required String currentContext,
  }) =>
      '''
Exercício: $exerciseName
Grupo muscular: $muscleGroup
Equipamento: $equipment
Dificuldade: $difficulty
Faixa de repetições objetivo: $targetReps

Histórico de treinos anteriores (últimas sessões):
$historyContext

Sessão atual (dados coletados):
$currentContext

Pergunta: Baseado nisso, recomenda aumentar a carga para a próxima série? Se sim, quanto (+kg). Se estiver na margem de falha mantenha. Se passou da capacidade sugira regressão (-kg) ou menos reps. Se atingiu o topo de reps aumente a carga. Se for repetições (flexões) aumente reps antes de progressionar. Responda em 1-2 frases práticas.''';

  /// Suggests a substitute exercise from the **same muscle group** when the
  /// user can't perform the original (injury, lack of equipment, etc.)
  ///
  /// [originalExercise]   name of the exercise to replace
  /// [muscleGroup]        the muscle group it targets (Peito, Costas, etc.)
  /// [equipment]          equipment the user has available
  /// [difficulty]         user level ('Iniciante', 'Intermediário', 'Avançado')
  ///
  /// Returns the LLM-suggested substitute name, or null on failure.
  Future<String?> getExerciseSubstitution({
    required String originalExercise,
    required String muscleGroup,
    required String equipment,
    required String difficulty,
  }) async {
    final system = 'Você é um experiente personal trainer (NASM-CPT, CSCS) '
        'especializado em correção de exercícios. Responda diretamente e '
        'objetivamente, máximo 1 frase, sem markdown.';
    final user = 'Exercício original: $originalExercise\n'
        'Grupo muscular: $muscleGroup\n'
        'Equipamento disponível: $equipment\n'
        'Nível: $difficulty\n\n'
        'Sugira um exercício substituto que trabalhe o MESMO grupo muscular, '
        'adaptando-se ao equipamento e nível disponíveis. Justifique brevemente '
        'por que é uma boa substituição.';

    final resp = await getRawAdviceWithSystem(system, user);
    return resp;
  }

  /// Generic LLM call with a custom system prompt.
  Future<String?> getRawAdviceWithSystem(String system, String user) async {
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
            {'role': 'system', 'content': system},
            {'role': 'user', 'content': user},
          ],
          'max_tokens': 320,
          'temperature': 0.4,
        }),
      );

      if (resp.statusCode != 200) return null;
      final body = _extractJsonFromSse(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      final msg = (body['choices'] as List).first['message'] as Map<String, dynamic>;
      return (msg['content'] as String).trim();
    } catch (_) {
      return null;
    }
  }

  String _formatCurrentSession(List<GymSet> sets) {
    if (sets.isEmpty) return 'Nenhuma série registrada ainda.';
    final buffer = StringBuffer();
    for (int i = 0; i < sets.length; i++) {
      final s = sets[i];
      buffer.writeln('- Série ${i + 1}: ${s.weight.toStringAsFixed(1)}kg x ${s.reps} reps');
    }
    return buffer.toString();
  }

  /// Extracts JSON from SSE stream response.
  /// The 9router endpoint returns a response like:
  ///   \n\n\n{json}\ndata: [DONE]\n
  /// This helper finds the line that contains valid JSON and parses it.
  Map<String, dynamic>? _extractJsonFromSse(String body) {
    for (final line in body.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      // If SSE format, extract from data: prefix
      if (trimmed.startsWith('data:')) {
        final jsonStr = trimmed.substring(5).trim();
        if (jsonStr.contains('[DONE]')) continue;
        try {
          return jsonDecode(jsonStr) as Map<String, dynamic>;
        } catch (_) {
          continue;
        }
      }
      // Direct JSON line (starts with { and not [DONE])
      if (trimmed.startsWith('{')) {
        try {
          return jsonDecode(trimmed) as Map<String, dynamic>;
        } catch (_) {
          continue;
        }
      }
    }
    // Fallback: try parsing entire body with leading/trailing whitespace stripped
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
