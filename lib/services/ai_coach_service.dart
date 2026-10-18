import '../models/gym_workout.dart';
import '../repositories/gym_repository.dart';
import 'ai_chat_client.dart';

/// Coach de treino com IA e fallbacks locais para os fluxos essenciais.
class AiCoachService {
  final GymRepository _repo;
  final AiChatClient _client;

  AiCoachService({GymRepository? repo, AiChatClient? client})
    : _repo = repo ?? GymRepository(),
      _client = client ?? AiChatClient();

  /// Builds a concise context string from the user's training history
  /// focused on the requested exercise name.
  /// Public wrapper to build history context for an exercise.
  String getHistoryForExercise(String exerciseName) =>
      _buildHistoryContext(exerciseName);

  String _buildHistoryContext(String exerciseName) {
    final history = _repo.getHistoryForExercise(exerciseName);
    if (history.isEmpty) return 'Nenhum histórico anterior deste exercício.';

    // Keep only the last 4 sessions for context window limits.
    final recent = history.length <= 4
        ? history
        : history.sublist(history.length - 4);
    final buffer = StringBuffer();
    for (final sess in recent) {
      final exData = sess.exercises.firstWhere(
        (e) => e.exerciseName == exerciseName,
        orElse: () => throw Exception('exercise not found in session'),
      );
      final completedSets = exData.sets.where((s) => s.isCompleted).toList();
      if (completedSets.isEmpty) continue;

      final heaviest = completedSets
          .map((s) => s.weight)
          .reduce((a, b) => a > b ? a : b);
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

    final advice = await _client.complete(
      systemPrompt: system,
      userPrompt: user,
      maxTokens: 220,
    );
    if (advice != null) {
      return advice
          .split('\n')
          .takeWhile((l) => l.trim().isNotEmpty)
          .join('\n');
    }
    return _fallbackProgressionAdvice(currentSets, targetReps);
  }

  /// Generic raw LLM call — used by the post-workout summary which
  /// builds its own custom prompt.
  Future<String?> getRawAdvice(String prompt) async {
    return _client.complete(userPrompt: prompt, maxTokens: 320);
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
    final system =
        'Você é um experiente personal trainer (NASM-CPT, CSCS) '
        'especializado em correção de exercícios. Responda diretamente e '
        'objetivamente, máximo 1 frase, sem markdown.';
    final user =
        'Exercício original: $originalExercise\n'
        'Grupo muscular: $muscleGroup\n'
        'Equipamento disponível: $equipment\n'
        'Nível: $difficulty\n\n'
        'Sugira um exercício substituto que trabalhe o MESMO grupo muscular, '
        'adaptando-se ao equipamento e nível disponíveis. Justifique brevemente '
        'por que é uma boa substituição.';

    final response = await getRawAdviceWithSystem(system, user);
    if (response != null && response.isNotEmpty) return response;

    final candidates = _repo
        .getAllExercises()
        .where(
          (exercise) =>
              exercise.name.toLowerCase() != originalExercise.toLowerCase() &&
              exercise.muscleGroup.toLowerCase() == muscleGroup.toLowerCase(),
        )
        .toList();
    if (candidates.isEmpty) return null;

    final sameEquipment = candidates.where(
      (exercise) => exercise.equipment.toLowerCase() == equipment.toLowerCase(),
    );
    return (sameEquipment.isNotEmpty ? sameEquipment.first : candidates.first)
        .name;
  }

  /// Generic LLM call with a custom system prompt.
  Future<String?> getRawAdviceWithSystem(String system, String user) async {
    return _client.complete(
      systemPrompt: system,
      userPrompt: user,
      maxTokens: 320,
    );
  }

  String _fallbackProgressionAdvice(List<GymSet> sets, String targetReps) {
    final completed = sets.where((set) => set.isCompleted).toList();
    if (completed.isEmpty) {
      return 'Complete pelo menos uma série para receber uma recomendação de progressão.';
    }

    final range = RegExp(r'(\d+)\s*-\s*(\d+)').firstMatch(targetReps);
    final lower = int.tryParse(range?.group(1) ?? '') ?? 8;
    final upper = int.tryParse(range?.group(2) ?? '') ?? 12;
    final minReps = completed
        .map((set) => set.reps)
        .reduce((a, b) => a < b ? a : b);
    final allAtTop = completed.every((set) => set.reps >= upper);
    final usesLoad = completed.any((set) => set.weight > 0);

    if (allAtTop) {
      return usesLoad
          ? 'Você atingiu o topo da faixa. Na próxima sessão, aumente a carga cerca de 2,5–5% e volte para perto de $lower reps.'
          : 'Você atingiu o topo da faixa. Na próxima sessão, aumente 1–2 repetições ou use uma variação mais difícil.';
    }
    if (minReps < lower) {
      return 'Mantenha a carga atual e priorize completar todas as séries com pelo menos $lower repetições e boa técnica.';
    }
    return 'Mantenha a carga e tente aproximar todas as séries de $upper repetições antes de aumentar o peso.';
  }

  String _formatCurrentSession(List<GymSet> sets) {
    if (sets.isEmpty) return 'Nenhuma série registrada ainda.';
    final buffer = StringBuffer();
    for (int i = 0; i < sets.length; i++) {
      final s = sets[i];
      buffer.writeln(
        '- Série ${i + 1}: ${s.weight.toStringAsFixed(1)}kg x ${s.reps} reps',
      );
    }
    return buffer.toString();
  }
}
