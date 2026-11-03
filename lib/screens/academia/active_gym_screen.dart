import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:vibration/vibration.dart';
import 'package:flutter/services.dart';
import '../../theme/app_theme.dart';
import '../../models/gym_workout.dart';
import '../../models/workout.dart';
import '../../models/activity_modality.dart';
import '../../repositories/gym_repository.dart';
import '../../models/training_session.dart';
import '../../repositories/workout_repository.dart';
import '../corrida_ativa/workout_completed_screen.dart';
import 'widgets/exercise_detail_dialog.dart';
import 'widgets/exercise_media.dart';
import 'widgets/exercise_picker_sheet.dart';

enum _ExerciseChangeKind { additions, substitutions, removals, sets }

class _RemovedExerciseRecord {
  const _RemovedExerciseRecord(this.exercise, this.index);

  final GymWorkoutExercise exercise;
  final int index;
}

class _SubstitutionRecord {
  const _SubstitutionRecord(this.previous, this.replacement);

  final GymWorkoutExercise previous;
  final GymWorkoutExercise replacement;
}

class ActiveGymScreen extends StatefulWidget {
  final GymWorkoutSheet sheet;
  const ActiveGymScreen({super.key, required this.sheet});

  @override
  State<ActiveGymScreen> createState() => _ActiveGymScreenState();
}

class _ActiveGymScreenState extends State<ActiveGymScreen> {
  late Stopwatch _stopwatch;
  Timer? _timer;

  // Exercises state (copy so we don't pollute the sheet template)
  final List<GymWorkoutExercise> _exercises = [];

  // Original exercises snapshot for reverting
  late final List<GymWorkoutExercise> _originalExercises;

  // Tracks whether the workout structure was modified
  bool _wasModified = false;

  // Alterações estruturais feitas durante o treino, usadas para permitir
  // escolher o que manter na ficha ao finalizar.
  final List<GymWorkoutExercise> _addedExercises = [];
  final List<_RemovedExerciseRecord> _removedExercises = [];
  final List<_SubstitutionRecord> _substitutions = [];
  bool _setStructureModified = false;

  // Tracks which exercises had at least one completed set this session
  final Set<String> _exercisesWithCompletion = {};

  // Workout timer pause state
  bool _isWorkoutPaused = false;

  // Current exercise index (one exercise per screen)
  int _currentExerciseIndex = 0;
  int _targetNextExerciseIndex = -1;

  // Scroll horizontal dos badges/pills de exercícios
  final ScrollController _exercisePillScrollController = ScrollController();
  final Map<int, GlobalKey> _exercisePillKeys = {};

  // TTS & Vibration
  final FlutterTts _tts = FlutterTts();

  // Rest Timer State
  Timer? _restTimer;
  int _restSecondsRemaining = 0;
  int _restTotalSeconds = 0;
  bool _isRestTimerActive = false;
  bool _isRestBetweenExercises = false;
  int _restBetweenSetsSeconds = 60;
  int _restBetweenExercisesSeconds = 120;

  @override
  void initState() {
    super.initState();
    _stopwatch = Stopwatch()..start();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });

    _initTts();

    // Deep copy exercises/sets (initialize values to 0 / 0.0 so they start empty and show placeholder/hover)
    for (var ex in widget.sheet.exercises) {
      final copiedSets = ex.sets
          .map((s) => GymSet(reps: 0, weight: 0.0, isCompleted: false))
          .toList();
      _exercises.add(
        GymWorkoutExercise(exercise: ex.exercise, sets: copiedSets),
      );
    }

    // Snapshot original exercises for revert capability
    _originalExercises = widget.sheet.exercises
        .map(
          (ex) => GymWorkoutExercise(
            exercise: ex.exercise,
            sets: ex.sets
                .map(
                  (s) => GymSet(
                    reps: s.reps,
                    weight: s.weight,
                    isCompleted: false,
                  ),
                )
                .toList(),
          ),
        )
        .toList();

    _restBetweenSetsSeconds = widget.sheet.restBetweenSets;
    _restBetweenExercisesSeconds = widget.sheet.restBetweenExercises;

    _currentExerciseIndex = _getActiveExerciseIndex();
    if (_currentExerciseIndex == -1) _currentExerciseIndex = 0;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _centerExercisePill(_currentExerciseIndex),
    );
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage("pt-BR");
      await _tts.setSpeechRate(0.5);
    } catch (e) {
      debugPrint("Erro inicializando TTS: $e");
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _restTimer?.cancel();
    _stopwatch.stop();
    _tts.stop();
    _exercisePillScrollController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return hours > 0
        ? '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}'
        : '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }

  void _toggleSetCompletion(int setIndex) {
    setState(() {
      final setItem = _exercises[_currentExerciseIndex].sets[setIndex];
      final bool wasCompleted = setItem.isCompleted;
      setItem.isCompleted = !wasCompleted;

      if (setItem.isCompleted) {
        // Haptic feedback for completion
        HapticFeedback.mediumImpact();

        // Fallback to history first, then to template values if empty
        final lastComp = _getLastCompletionForExercise(
          _exercises[_currentExerciseIndex].exercise.name,
        );
        double fallbackWeight = 0.0;
        int fallbackReps = 0;

        if (lastComp != null) {
          final List<dynamic> weights = lastComp['weights'] ?? [];
          final List<dynamic> reps = lastComp['repsPerSet'] ?? [];
          if (setIndex < weights.length) {
            fallbackWeight = (weights[setIndex] as num).toDouble();
          }
          if (setIndex < reps.length) {
            fallbackReps = (reps[setIndex] as num).toInt();
          }
        }

        if (fallbackWeight == 0.0) {
          final targetSet =
              widget.sheet.exercises[_currentExerciseIndex].sets[setIndex];
          fallbackWeight = targetSet.weight;
        }
        if (fallbackReps == 0) {
          final targetSet =
              widget.sheet.exercises[_currentExerciseIndex].sets[setIndex];
          fallbackReps = targetSet.reps;
        }

        if (setItem.weight == 0.0) {
          setItem.weight = fallbackWeight;
        }
        if (setItem.reps == 0) {
          setItem.reps = fallbackReps;
        }

        _exercisesWithCompletion.add(
          _exercises[_currentExerciseIndex].exercise.id,
        );
        Vibration.vibrate(duration: 50);

        final justCompletedExercise = _isCurrentExerciseComplete;
        final nextUncompleted = _findNextUncompletedExerciseIndex();
        _isRestBetweenExercises =
            justCompletedExercise && nextUncompleted != -1;
        _targetNextExerciseIndex = _isRestBetweenExercises
            ? nextUncompleted
            : -1;
        final restSeconds = _isRestBetweenExercises
            ? _restBetweenExercisesSeconds
            : _restBetweenSetsSeconds;
        _startRestTimer(restSeconds);
      } else {
        HapticFeedback.lightImpact();
      }
    });
  }

  Future<void> _handleSetToggle(int setIndex) async {
    final sets = _exercises[_currentExerciseIndex].sets;
    final setItem = sets[setIndex];

    // Concluir série continua direto, sem confirmação.
    if (!setItem.isCompleted) {
      _toggleSetCompletion(setIndex);
      return;
    }

    // Desmarcar uma série concluída volta o progresso; as séries seguintes
    // também são desmarcadas para manter a ordem coerente.
    final hasLaterCompleted = sets.skip(setIndex + 1).any((s) => s.isCompleted);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Voltar série?',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          hasLaterCompleted
              ? 'Deseja desmarcar esta série? As séries seguintes também serão desmarcadas.'
              : 'Deseja desmarcar esta série concluída?',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
            ),
            child: const Text(
              'VOLTAR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      for (int i = setIndex; i < sets.length; i++) {
        sets[i].isCompleted = false;
      }
      _isRestBetweenExercises = false;
      _targetNextExerciseIndex = -1;
    });
    HapticFeedback.lightImpact();
  }

  void _startRestTimer(int seconds) {
    _restTimer?.cancel();
    setState(() {
      _restTotalSeconds = seconds;
      _restSecondsRemaining = seconds;
      _isRestTimerActive = true;
    });
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;

      bool finished = false;
      setState(() {
        if (_restSecondsRemaining > 0) {
          _restSecondsRemaining--;
        } else {
          _isRestTimerActive = false;
          _restTimer?.cancel();
          finished = true;
        }
      });

      if (finished) {
        _triggerRestCompletedAlert();
      }
    });
  }

  Future<void> _triggerRestCompletedAlert() async {
    Vibration.vibrate(pattern: [0, 300, 100, 300]);

    try {
      if (_isRestBetweenExercises) {
        final target = _targetNextExerciseIndex != -1
            ? _targetNextExerciseIndex
            : _findNextUncompletedExerciseIndex();
        final nextName = (target != -1 && target < _exercises.length)
            ? _exercises[target].exercise.name
            : '';
        await _tts.speak(
          nextName.isEmpty
              ? "Descanso concluído! Próximo exercício."
              : "Descanso concluído! Próximo exercício: $nextName.",
        );
      } else {
        await _tts.speak(
          "Descanso concluído! Prepare-se para a próxima série.",
        );
      }
    } catch (e) {
      debugPrint("TTS error: $e");
    }

    if (_isRestBetweenExercises && mounted) {
      final target = _targetNextExerciseIndex != -1
          ? _targetNextExerciseIndex
          : _findNextUncompletedExerciseIndex();
      _targetNextExerciseIndex = -1;
      _isRestBetweenExercises = false;
      if (target != -1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _goToExercise(target);
          }
        });
      }
    }
  }

  void _adjustRestTimer(int deltaSeconds) {
    setState(() {
      _restSecondsRemaining = (_restSecondsRemaining + deltaSeconds).clamp(
        0,
        999,
      );
      if (_restSecondsRemaining == 0) {
        _isRestTimerActive = false;
        _restTimer?.cancel();
        _triggerRestCompletedAlert();
      }
    });
  }

  void _skipRestTimer() {
    setState(() {
      _isRestTimerActive = false;
      _restTimer?.cancel();
      if (_isRestBetweenExercises) {
        final target = _targetNextExerciseIndex != -1
            ? _targetNextExerciseIndex
            : _findNextUncompletedExerciseIndex();
        _targetNextExerciseIndex = -1;
        _isRestBetweenExercises = false;
        if (target != -1) {
          _goToExercise(target);
        }
      }
    });
  }

  int _findNextUncompletedExerciseIndex([int? fromIndex]) {
    if (_exercises.isEmpty) return -1;
    final start = fromIndex ?? _currentExerciseIndex;
    for (int offset = 1; offset <= _exercises.length; offset++) {
      final idx = (start + offset) % _exercises.length;
      final ex = _exercises[idx];
      final isDone = ex.sets.every((s) => s.isCompleted);
      if (!isDone) {
        return idx;
      }
    }
    return -1; // Todos os exercícios concluídos
  }

  void _goToExercise(int index) {
    if (index >= 0 && index < _exercises.length) {
      HapticFeedback.selectionClick();
      setState(() {
        _currentExerciseIndex = index;
        // Evita que um alvo de descanso antigo interfira na navegação manual.
        _targetNextExerciseIndex = -1;
        _isRestBetweenExercises = false;
      });
      _centerExercisePill(index);
    }
  }

  void _centerExercisePill(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pillContext = _exercisePillKeys[index]?.currentContext;
      if (pillContext == null) return;
      Scrollable.ensureVisible(
        pillContext,
        alignment: 0.5,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    });
  }

  bool get _isCurrentExerciseComplete {
    final ex = _exercises[_currentExerciseIndex];
    return ex.sets.every((s) => s.isCompleted);
  }

  Future<void> _finishWorkout() async {
    _stopwatch.stop();
    _timer?.cancel();
    _restTimer?.cancel();

    int completedSetsCount = 0;
    int totalSetsCount = 0;
    for (var ex in _exercises) {
      for (var s in ex.sets) {
        totalSetsCount++;
        if (s.isCompleted) {
          completedSetsCount++;
        }
      }
    }

    final durationSeconds = _stopwatch.elapsed.inSeconds;

    // If the workout structure was modified (added/removed exercises or sets),
    // ask the user whether to keep the changes in the sheet or revert.
    List<GymWorkoutExercise> exercisesToSave = _exercises;
    if (_wasModified && _hasStructuralChanges) {
      final keptChanges = await _showSaveChangesDialog();
      if (keptChanges != null) {
        exercisesToSave = _applyChangeSelection(keptChanges);
      }
    }

    // Save exercises to sheet (only those with completions)
    final updatedExercises = exercisesToSave.map((current) {
      final hadCompletion = current.sets.any((s) => s.isCompleted);
      if (hadCompletion) {
        return GymWorkoutExercise(
          exercise: current.exercise,
          sets: current.sets
              .map(
                (s) =>
                    GymSet(reps: s.reps, weight: s.weight, isCompleted: false),
              )
              .toList(),
        );
      }
      return current;
    }).toList();

    final updatedSheet = GymWorkoutSheet(
      id: widget.sheet.id,
      name: widget.sheet.name,
      exercises: updatedExercises,
      lastCompleted: DateTime.now(),
      restBetweenSets: _restBetweenSetsSeconds,
      restBetweenExercises: _restBetweenExercisesSeconds,
    );
    await GymRepository().updateSheet(updatedSheet);

    final gymExerciseDetails = _exercises.map((e) {
      final completedSets = e.sets.where((s) => s.isCompleted).length;
      return {
        'name': e.exercise.name,
        'completedSetsCount': completedSets,
        'totalSets': e.sets.length,
        'repsPerSet': e.sets.map((s) => s.reps).toList(),
        'weights': e.sets.map((s) => s.weight).toList(),
      };
    }).toList();

    final workout = Workout(
      title: widget.sheet.name,
      date: DateTime.now(),
      totalSeconds: durationSeconds,
      intervalsCompleted: completedSetsCount,
      totalIntervals: totalSetsCount,
      distance: 0.0,
      path: [],
      splits: [],
      modality: ActivityModality.gym,
      gymExerciseNames: _exercises.map((e) => e.exercise.name).toList(),
      gymExerciseDetails: gymExerciseDetails,
    );
    await WorkoutRepository().addWorkout(workout);

    // Save completed session to training history
    final session = TrainingSession(
      sheetId: widget.sheet.id,
      sheetName: widget.sheet.name,
      completedAt: DateTime.now(),
      durationSeconds: durationSeconds,
      exercises: _exercises
          .map(
            (e) => SessionExerciseData(
              exerciseId: e.exercise.id,
              exerciseName: e.exercise.name,
              muscleGroup: e.exercise.muscleGroup,
              equipment: e.exercise.equipment,
              sets: e.sets
                  .map(
                    (s) => GymSet(
                      reps: s.reps,
                      weight: s.weight,
                      isCompleted: s.isCompleted,
                    ),
                  )
                  .toList(),
            ),
          )
          .toList(),
    );
    await GymRepository().saveToHistory(session);

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => WorkoutCompletedScreen(workout: workout),
        ),
      );
    }
  }

  Future<bool> _onWillPop() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Abandonar Treino',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
        ),
        content: const Text(
          'Deseja realmente abandonar o treino atual? Seus dados não serão salvos.',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'ABANDONAR',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  int _getActiveExerciseIndex() {
    for (int i = 0; i < _exercises.length; i++) {
      final hasIncomplete = _exercises[i].sets.any((s) => !s.isCompleted);
      if (hasIncomplete) return i;
    }
    return -1;
  }

  Map<String, dynamic>? _getLastCompletionForExercise(String exerciseName) {
    final workouts = WorkoutRepository().workouts;
    for (var w in workouts) {
      if (w.modality == ActivityModality.gym && w.gymExerciseDetails != null) {
        for (var detail in w.gymExerciseDetails!) {
          if (detail['name'] == exerciseName) {
            return detail;
          }
        }
      }
    }
    return null;
  }

  double _calculateTotalVolume() {
    double volume = 0.0;
    for (var ex in _exercises) {
      for (var s in ex.sets) {
        if (s.isCompleted) {
          volume += s.reps * s.weight;
        }
      }
    }
    return volume;
  }

  @override
  Widget build(BuildContext context) {
    final elapsedTimeStr = _formatDuration(_stopwatch.elapsed);

    // Detectado no contexto da tela (fora do Scaffold), porque o Scaffold
    // remove o viewInsets do corpo quando redimensiona para o teclado.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    int completedSetsCount = 0;
    int totalSetsCount = 0;
    int completedExercisesCount = 0;
    for (var ex in _exercises) {
      for (var s in ex.sets) {
        totalSetsCount++;
        if (s.isCompleted) {
          completedSetsCount++;
        }
      }
      if (ex.sets.isNotEmpty && ex.sets.every((s) => s.isCompleted)) {
        completedExercisesCount++;
      }
    }
    final int totalExercisesCount = _exercises.length;
    final double completionPercentage = totalSetsCount > 0
        ? (completedSetsCount / totalSetsCount)
        : 0.0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        // Durante o descanso o AppBar some para o overlay ocupar a tela toda.
        appBar: _isRestTimerActive
            ? null
            : AppBar(
                backgroundColor: AppColors.background,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.close, color: AppColors.primary),
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final shouldPop = await _onWillPop();
                    if (shouldPop) {
                      navigator.pop();
                    }
                  },
                ),
                title: Text(
                  widget.sheet.name.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Anybody',
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryContainer,
                    fontSize: 16,
                  ),
                ),
                actions: _isRestTimerActive
                    ? null
                    : [
                        IconButton(
                          icon: const Icon(
                            Icons.add,
                            color: AppColors.primaryContainer,
                          ),
                          tooltip: 'Adicionar exercício',
                          onPressed: _addExercise,
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(
                            Icons.swap_horiz_rounded,
                            color: AppColors.primaryContainer,
                          ),
                          tooltip: 'Substituir exercício',
                          onPressed: _showReplaceExercisePicker,
                        ),
                        const SizedBox(width: 8),
                        PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert,
                            color: AppColors.onSurfaceVariant,
                          ),
                          tooltip: 'Mais opções',
                          onSelected: (value) {
                            if (value == 'remove_exercise') {
                              _showRemoveExerciseDialog();
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'remove_exercise',
                              child: Text('Remover exercício atual'),
                            ),
                          ],
                        ),
                        const SizedBox(width: 4),
                      ],
              ),
        body: Stack(
          children: [
            Column(
              children: [
                // Timer & Volume Header (oculto com o teclado aberto para
                // liberar espaço para as séries)
                if (!keyboardOpen)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    color: AppColors.surfaceContainerLow,
                    child: Wrap(
                      alignment: WrapAlignment.spaceAround,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 4,
                      children: [
                        _buildHeaderStat(
                          'TEMPO',
                          elapsedTimeStr,
                          _isWorkoutPaused
                              ? Icons.pause_circle_filled
                              : Icons.timer_outlined,
                          valueColor: AppColors.primary,
                        ),
                        if (!_isRestTimerActive)
                          IconButton(
                            icon: Icon(
                              _isWorkoutPaused ? Icons.play_arrow : Icons.pause,
                              color: AppColors.onSurfaceVariant,
                              size: 18,
                            ),
                            onPressed: _toggleWorkoutPause,
                            tooltip: _isWorkoutPaused
                                ? 'Retomar treino'
                                : 'Pausar treino',
                          ),
                        _buildHeaderStat(
                          'EXERCÍCIOS',
                          '$completedExercisesCount/$totalExercisesCount',
                          Icons.done_all_rounded,
                          valueColor: AppColors.primaryContainer,
                        ),
                        _buildHeaderStat(
                          'VOLUME',
                          '${_calculateTotalVolume().toStringAsFixed(0)} kg',
                          Icons.fitness_center_rounded,
                          valueColor: Colors.amberAccent,
                        ),
                        Tooltip(
                          message: 'Descanso entre séries e exercícios',
                          child: GestureDetector(
                            onTap: _showRestSettings,
                            behavior: HitTestBehavior.opaque,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.timer_outlined,
                                  color: AppColors.onSurfaceVariant,
                                  size: 20,
                                ),
                                const SizedBox(width: 4),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'S ${_restBetweenSetsSeconds}s',
                                      style: const TextStyle(
                                        color: AppColors.onSurfaceVariant,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'E ${_restBetweenExercisesSeconds}s',
                                      style: const TextStyle(
                                        color: AppColors.onSurfaceVariant,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Progress Bar
                Container(
                  height: 4,
                  width: double.infinity,
                  color: AppColors.surfaceContainerLow,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: completionPercentage,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.primaryContainer,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Interactive horizontal exercise pill selector (some com o
                // teclado aberto; o nome do exercício continua no card)
                if (!keyboardOpen)
                  Container(
                    height: 38,
                    margin: const EdgeInsets.only(top: 4, bottom: 8),
                    child: ListView.separated(
                      controller: _exercisePillScrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      scrollDirection: Axis.horizontal,
                      itemCount: _exercises.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, i) {
                        final isActive = i == _currentExerciseIndex;
                        final isDone = _exercises[i].sets.every(
                          (s) => s.isCompleted,
                        );
                        final ex = _exercises[i];
                        return InkWell(
                          key: _exercisePillKeys.putIfAbsent(
                            i,
                            () => GlobalKey(),
                          ),
                          onTap: () => _goToExercise(i),
                          borderRadius: BorderRadius.circular(8),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.primaryContainer.withValues(
                                      alpha: 0.22,
                                    )
                                  : (isDone
                                        ? AppColors.primaryContainer.withValues(
                                            alpha: 0.08,
                                          )
                                        : AppColors.surfaceContainerHigh),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isActive
                                    ? AppColors.primaryContainer
                                    : (isDone
                                          ? AppColors.primaryContainer
                                                .withValues(alpha: 0.35)
                                          : AppColors.outlineVariant.withValues(
                                              alpha: 0.2,
                                            )),
                                width: isActive ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isDone)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 5),
                                    child: Icon(
                                      Icons.check_circle_rounded,
                                      size: 14,
                                      color: AppColors.primaryContainer,
                                    ),
                                  )
                                else
                                  Container(
                                    width: 16,
                                    height: 16,
                                    margin: const EdgeInsets.only(right: 5),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isActive
                                          ? AppColors.primaryContainer
                                          : AppColors.outlineVariant.withValues(
                                              alpha: 0.3,
                                            ),
                                    ),
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        color: isActive
                                            ? AppColors.onPrimaryFixed
                                            : AppColors.onSurfaceVariant,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'JetBrains Mono',
                                      ),
                                    ),
                                  ),
                                Text(
                                  ex.exercise.name,
                                  style: TextStyle(
                                    color: isActive
                                        ? AppColors.primary
                                        : (isDone
                                              ? AppColors.onSurfaceVariant
                                              : AppColors.onSurfaceVariant
                                                    .withValues(alpha: 0.7)),
                                    fontSize: 11,
                                    fontWeight: isActive
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    fontFamily: 'Anybody',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // Exercise display (with smooth animated slide and fade switcher)
                Expanded(
                  key: const ValueKey('activeExerciseEditor'),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.1, 0.0),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                    child: SingleChildScrollView(
                      key: ValueKey<int>(_currentExerciseIndex),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.only(
                        left: 16,
                        right: 16,
                        top: keyboardOpen ? 8 : 16,
                        bottom: keyboardOpen ? 24 : 16,
                      ),
                      child: _buildExerciseCard(
                        _exercises[_currentExerciseIndex],
                        _currentExerciseIndex,
                      ),
                    ),
                  ),
                ),

                // Bottom control panel (only when rest timer is NOT active and
                // the keyboard is closed)
                if (!_isRestTimerActive && !keyboardOpen) _buildControlPanel(),
              ],
            ),

            // Full-screen rest timer overlay
            if (_isRestTimerActive) Positioned.fill(child: _buildRestOverlay()),
          ],
        ),
      ),
    );
  }

  void _toggleWorkoutPause() {
    setState(() {
      _isWorkoutPaused = !_isWorkoutPaused;
      if (_isWorkoutPaused) {
        _stopwatch.stop();
      } else {
        _stopwatch.start();
      }
    });
  }

  Future<void> _confirmAddSet(int exIdx) async {
    final setCount = _exercises[exIdx].sets.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Adicionar série?',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Deseja adicionar mais uma série? A ficha passará de '
          '$setCount para ${setCount + 1} séries.',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
            ),
            child: const Text(
              'ADICIONAR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _addSet(exIdx);
    }
  }

  void _addSet(int exIdx) {
    setState(() {
      _wasModified = true;
      _setStructureModified = true;
      _exercises[exIdx].sets.add(
        GymSet(reps: 0, weight: 0.0, isCompleted: false),
      );
    });
  }

  Future<void> _confirmRemoveSet(int exIdx) async {
    final sets = _exercises[exIdx].sets;
    if (sets.length <= 1) return;
    // Don't allow removing sets after the current incomplete one
    final completedCount = sets.takeWhile((s) => s.isCompleted).length;
    if (sets.length - 1 <= completedCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não é possível remover essa série: ela já foi concluída ou é a atual.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Remover série?',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Deseja remover a última série? A ficha passará de '
          '${sets.length} para ${sets.length - 1} séries.',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.withValues(alpha: 0.2),
              foregroundColor: Colors.redAccent,
              elevation: 0,
            ),
            child: const Text(
              'REMOVER',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _removeSet(exIdx);
    }
  }

  void _removeSet(int exIdx) {
    final sets = _exercises[exIdx].sets;
    if (sets.length <= 1) return;
    // Don't allow removing sets after the current incomplete one
    final completedCount = sets.takeWhile((s) => s.isCompleted).length;
    if (sets.length - 1 > completedCount) {
      setState(() {
        _wasModified = true;
        _setStructureModified = true;
        sets.removeLast();
      });
    }
  }

  Future<void> _addExercise() async {
    final allExercises = GymRepository().getAllExercises();
    final usedIds = _exercises.map((e) => e.exercise.id).toSet();
    final available = allExercises
        .where((e) => !usedIds.contains(e.id))
        .toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Todos os exercícios já foram adicionados.'),
          backgroundColor: AppColors.primaryContainer,
        ),
      );
      return;
    }

    final result = await showExercisePickerSheet(
      context: context,
      title: 'ADICIONAR EXERCÍCIO',
      exercises: available,
      multiSelect: true,
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        _wasModified = true;
        for (final exercise in result) {
          final newSets = List<GymSet>.generate(
            3,
            (i) => GymSet(reps: 0, weight: 0.0, isCompleted: false),
          );
          final newExercise = GymWorkoutExercise(
            exercise: exercise,
            sets: newSets,
          );
          _addedExercises.add(newExercise);
          _exercises.add(newExercise);
        }
      });
    }
  }

  void _removeExercise(int exIdx) {
    setState(() {
      _wasModified = true;
      final removed = _exercises.removeAt(exIdx);
      _removedExercises.add(_RemovedExerciseRecord(removed, exIdx));
      if (_currentExerciseIndex >= _exercises.length) {
        _currentExerciseIndex = _exercises.length - 1;
      }
    });
  }

  bool get _hasStructuralChanges =>
      _addedExercises.isNotEmpty ||
      _substitutions.isNotEmpty ||
      _removedExercises.isNotEmpty ||
      (_setStructureModified && _countSetStructureChanges() > 0);

  Future<Set<_ExerciseChangeKind>?> _showSaveChangesDialog() {
    final hasAdditions = _addedExercises.isNotEmpty;
    final hasSubstitutions = _substitutions.isNotEmpty;
    final hasRemovals = _removedExercises.isNotEmpty;
    final changedSetExercises = _countSetStructureChanges();
    final hasSetChanges = _setStructureModified && changedSetExercises > 0;

    final selected = <_ExerciseChangeKind>{
      if (hasAdditions) _ExerciseChangeKind.additions,
      if (hasSubstitutions) _ExerciseChangeKind.substitutions,
      if (hasRemovals) _ExerciseChangeKind.removals,
      if (hasSetChanges) _ExerciseChangeKind.sets,
    };

    return showDialog<Set<_ExerciseChangeKind>>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Widget buildOption({
            required _ExerciseChangeKind kind,
            required String title,
            required String subtitle,
          }) {
            return CheckboxListTile(
              value: selected.contains(kind),
              onChanged: (value) {
                setDialogState(() {
                  if (value == true) {
                    selected.add(kind);
                  } else {
                    selected.remove(kind);
                  }
                });
              },
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.primaryContainer,
              checkColor: AppColors.onPrimaryFixed,
              title: Text(
                title,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                subtitle,
                style: TextStyle(
                  color: AppColors.onSurfaceVariant.withValues(alpha: 0.75),
                  fontSize: 11,
                ),
              ),
            );
          }

          return AlertDialog(
            backgroundColor: AppColors.surfaceContainerHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Manter alterações?',
              style: TextStyle(
                color: AppColors.primary,
                fontFamily: 'Anybody',
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Escolha o que deseja manter na ficha. O que ficar '
                    'desmarcado será descartado.',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (hasAdditions)
                    buildOption(
                      kind: _ExerciseChangeKind.additions,
                      title: 'Adições',
                      subtitle:
                          '${_addedExercises.length} exercício${_addedExercises.length > 1 ? 's' : ''} adicionado${_addedExercises.length > 1 ? 's' : ''}',
                    ),
                  if (hasSubstitutions)
                    buildOption(
                      kind: _ExerciseChangeKind.substitutions,
                      title: 'Substituições',
                      subtitle:
                          '${_substitutions.length} exercício${_substitutions.length > 1 ? 's' : ''} substituído${_substitutions.length > 1 ? 's' : ''}',
                    ),
                  if (hasRemovals)
                    buildOption(
                      kind: _ExerciseChangeKind.removals,
                      title: 'Exclusões',
                      subtitle:
                          '${_removedExercises.length} exercício${_removedExercises.length > 1 ? 's' : ''} removido${_removedExercises.length > 1 ? 's' : ''}',
                    ),
                  if (hasSetChanges)
                    buildOption(
                      kind: _ExerciseChangeKind.sets,
                      title: 'Séries',
                      subtitle:
                          '$changedSetExercises exercício${changedSetExercises > 1 ? 's' : ''} com séries adicionadas ou removidas',
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, <_ExerciseChangeKind>{}),
                child: const Text(
                  'DESCARTAR TUDO',
                  style: TextStyle(color: AppColors.onSurfaceVariant),
                ),
              ),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pop(ctx, Set<_ExerciseChangeKind>.of(selected)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: AppColors.onPrimaryFixed,
                ),
                child: const Text(
                  'MANTER',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  int _countSetStructureChanges() {
    int count = 0;
    for (final exercise in _exercises) {
      final originalIndex = _originalExercises.indexWhere(
        (original) => original.exercise.id == exercise.exercise.id,
      );
      if (originalIndex == -1) continue;
      if (_originalExercises[originalIndex].sets.length !=
          exercise.sets.length) {
        count++;
      }
    }
    return count;
  }

  List<GymWorkoutExercise> _applyChangeSelection(
    Set<_ExerciseChangeKind> keep,
  ) {
    final result = List<GymWorkoutExercise>.of(_exercises);

    // Desfaz substituições, voltando ao exercício anterior.
    if (!keep.contains(_ExerciseChangeKind.substitutions)) {
      for (final record in _substitutions.reversed) {
        final index = result.indexWhere(
          (exercise) => identical(exercise, record.replacement),
        );
        if (index != -1) {
          result[index] = record.previous;
        }
      }
    }

    // Remove os exercícios que foram adicionados nesta sessão.
    if (!keep.contains(_ExerciseChangeKind.additions)) {
      result.removeWhere(
        (exercise) =>
            _addedExercises.any((added) => identical(added, exercise)),
      );
    }

    // Reinsere os exercícios removidos, nas posições originais.
    if (!keep.contains(_ExerciseChangeKind.removals)) {
      final records = List<_RemovedExerciseRecord>.of(_removedExercises)
        ..sort((a, b) => a.index.compareTo(b.index));
      for (final record in records) {
        final index = record.index > result.length
            ? result.length
            : record.index;
        result.insert(index, record.exercise);
      }
    }

    // Restaura a quantidade original de séries dos exercícios mantidos.
    if (!keep.contains(_ExerciseChangeKind.sets)) {
      for (final exercise in result) {
        final originalIndex = _originalExercises.indexWhere(
          (original) => original.exercise.id == exercise.exercise.id,
        );
        if (originalIndex == -1) continue;
        final targetLength = _originalExercises[originalIndex].sets.length;
        if (exercise.sets.length > targetLength) {
          exercise.sets.removeRange(targetLength, exercise.sets.length);
        } else {
          while (exercise.sets.length < targetLength) {
            exercise.sets.add(GymSet(reps: 0, weight: 0.0, isCompleted: false));
          }
        }
      }
    }

    return result;
  }

  Future<void> _showReplaceExercisePicker() async {
    final allExercises = GymRepository().getAllExercises();
    final currentEx = _exercises[_currentExerciseIndex];
    final available = allExercises
        .where((e) => e.id != currentEx.exercise.id)
        .toList();
    // Começa filtrando pelo mesmo grupo muscular quando possível, mas o
    // usuário pode trocar o filtro para ver todos os exercícios.
    final hasSameGroup = available.any(
      (e) => e.muscleGroup == currentEx.exercise.muscleGroup,
    );

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nenhum outro exercício disponível.'),
          backgroundColor: AppColors.primaryContainer,
        ),
      );
      return;
    }

    final result = await showExercisePickerSheet(
      context: context,
      title: 'SUBSTITUIR EXERCÍCIO',
      subtitle: currentEx.exercise.name,
      exercises: available,
      initialGroup: hasSameGroup ? currentEx.exercise.muscleGroup : null,
    );

    if (result != null && result.isNotEmpty) {
      final replacement = result.first;
      setState(() {
        _wasModified = true;
        final current = _exercises[_currentExerciseIndex];
        final newSets = current.sets.asMap().entries.map((entry) {
          final idx = entry.key;
          final s = entry.value;
          if (s.isCompleted) {
            return GymSet(reps: s.reps, weight: s.weight, isCompleted: true);
          }
          final defaultReps = idx < current.sets.length
              ? current.sets[idx].reps
              : 10;
          return GymSet(reps: defaultReps, weight: 0.0, isCompleted: false);
        }).toList();
        final newExercise = GymWorkoutExercise(
          exercise: replacement,
          sets: newSets,
        );
        // Se o exercício substituído era uma adição, mantém a referência
        // atualizada para que o descarte de adições continue funcionando.
        final addedIndex = _addedExercises.indexWhere(
          (added) => identical(added, current),
        );
        if (addedIndex != -1) {
          _addedExercises[addedIndex] = newExercise;
        }
        _substitutions.add(_SubstitutionRecord(current, newExercise));
        _exercises[_currentExerciseIndex] = newExercise;
      });
    }
  }

  void _showRemoveExerciseDialog() {
    final currentEx = _exercises[_currentExerciseIndex];
    final canRemove = _exercises.length > 1;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Remover Exercício',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          canRemove
              ? 'Remover "${currentEx.exercise.name}" do treino?'
              : 'Você precisa ter pelo menos um exercício no treino.',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          if (canRemove)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _removeExercise(_currentExerciseIndex);
              },
              child: const Text(
                'REMOVER',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(GymWorkoutExercise ex, int exIdx) {
    final allComplete = ex.sets.every((s) => s.isCompleted);

    return Card(
      color: AppColors.surfaceContainer,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: allComplete
              ? AppColors.primaryContainer.withValues(alpha: 0.3)
              : AppColors.outlineVariant.withValues(alpha: 0.15),
          width: allComplete ? 2.0 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Category & Equipment Badges + Info Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(
                          alpha: 0.15,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        ex.exercise.muscleGroup.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primaryContainer,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.15,
                          ),
                        ),
                      ),
                      child: Text(
                        ex.exercise.equipment.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(
                    Icons.info_outline,
                    color: AppColors.primaryContainer,
                    size: 22,
                  ),
                  onPressed: () =>
                      showExerciseDetailSheet(context, ex.exercise),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                // Add/remove set buttons (only when not resting and exercise not complete)
                if (!_isRestTimerActive) ...[
                  IconButton(
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: AppColors.onSurfaceVariant,
                      size: 20,
                    ),
                    onPressed: ex.sets.length > 1
                        ? () => _confirmRemoveSet(exIdx)
                        : null,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Remover série',
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: AppColors.primaryContainer,
                      size: 20,
                    ),
                    onPressed: () => _confirmAddSet(exIdx),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Adicionar série',
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Exercise Name & Type (destaque principal, sem imagem)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primaryContainer.withValues(alpha: 0.30),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ex.exercise.name.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Anybody',
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                      letterSpacing: 0.6,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ex.exercise.type == 'calisthenics'
                        ? 'CALISTENIA • PESO CORPORAL'
                        : 'MUSCULAÇÃO • CARGA',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.75),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Current Exercise Set Progress Bar & Counter
            Builder(
              builder: (context) {
                final completedCount = ex.sets
                    .where((s) => s.isCompleted)
                    .length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'PROGRESSO DO EXERCÍCIO',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant.withValues(
                              alpha: 0.8,
                            ),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '$completedCount de ${ex.sets.length} séries concluídas',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              color: AppColors.primaryContainer,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Anybody',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: List.generate(ex.sets.length, (sIdx) {
                        final done = ex.sets[sIdx].isCompleted;
                        final isCurrent =
                            !done &&
                            (sIdx == 0 ||
                                ex.sets.take(sIdx).every((s) => s.isCompleted));
                        return Expanded(
                          child: Container(
                            margin: EdgeInsets.only(
                              right: sIdx < ex.sets.length - 1 ? 6 : 0,
                            ),
                            height: 6,
                            decoration: BoxDecoration(
                              color: done
                                  ? AppColors.primaryContainer
                                  : (isCurrent
                                        ? AppColors.primaryContainer.withValues(
                                            alpha: 0.45,
                                          )
                                        : AppColors.surfaceContainerHigh),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
            const Divider(height: 24, color: AppColors.outlineVariant),

            // Sets List Header Row
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
              child: Row(
                children: [
                  const SizedBox(
                    width: 32,
                    child: Center(
                      child: Text(
                        'SET',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: Center(
                            child: Text(
                              'PESO (KG)',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Center(
                            child: Text(
                              'REPETIÇÕES',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const SizedBox(
                    width: 50,
                    child: Center(
                      child: Text(
                        'STATUS',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Sets List
            ...ex.sets.asMap().entries.map((entry) {
              final setIdx = entry.key;
              final setItem = entry.value;
              final bool isNextAvailable =
                  setIdx == 0 ||
                  ex.sets.take(setIdx).every((s) => s.isCompleted);
              final bool isCurrentActive =
                  !setItem.isCompleted && isNextAvailable;
              final bool canInteract = isCurrentActive;
              final bool canToggle = isCurrentActive || setItem.isCompleted;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.transparent, width: 1.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Destaque da série atual removido a pedido do usuário.
                    Row(
                      children: [
                        // Set indicator badge
                        Container(
                          width: 32,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerHigh.withValues(
                              alpha: 0.4,
                            ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.transparent),
                          ),
                          child: Text(
                            '${setIdx + 1}',
                            style: TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'JetBrains Mono',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            children: [
                              // Edit weight
                              Expanded(
                                child: Builder(
                                  builder: (context) {
                                    final lastComp =
                                        _getLastCompletionForExercise(
                                          ex.exercise.name,
                                        );
                                    double? lastWeight;
                                    if (lastComp != null) {
                                      final List<dynamic> weights =
                                          lastComp['weights'] ?? [];
                                      if (setIdx < weights.length) {
                                        lastWeight = (weights[setIdx] as num)
                                            .toDouble();
                                      }
                                    }

                                    return GymActiveInput(
                                      key: ValueKey(
                                        '${setItem.hashCode}_weight',
                                      ),
                                      value: setItem.weight == 0.0
                                          ? ""
                                          : (setItem.weight ==
                                                    setItem.weight
                                                        .roundToDouble()
                                                ? setItem.weight
                                                      .toInt()
                                                      .toString()
                                                : setItem.weight
                                                      .toStringAsFixed(1)),
                                      label: 'KG',
                                      allowDecimal: true,
                                      placeholder: lastWeight != null
                                          ? (lastWeight ==
                                                    lastWeight.roundToDouble()
                                                ? lastWeight.toInt().toString()
                                                : lastWeight.toStringAsFixed(1))
                                          : "",
                                      lastValue: lastWeight != null
                                          ? (lastWeight ==
                                                    lastWeight.roundToDouble()
                                                ? lastWeight.toInt().toString()
                                                : lastWeight.toStringAsFixed(1))
                                          : null,
                                      isCompleted:
                                          setItem.isCompleted || !canInteract,
                                      onChanged: (val) {
                                        if (val.trim().isEmpty) {
                                          setItem.weight = 0.0;
                                        } else {
                                          setItem.weight =
                                              double.tryParse(val) ??
                                              setItem.weight;
                                        }
                                      },
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Edit target reps
                              Expanded(
                                child: Builder(
                                  builder: (context) {
                                    final lastComp =
                                        _getLastCompletionForExercise(
                                          ex.exercise.name,
                                        );
                                    int? lastReps;
                                    if (lastComp != null) {
                                      final List<dynamic> reps =
                                          lastComp['repsPerSet'] ?? [];
                                      if (setIdx < reps.length) {
                                        lastReps = (reps[setIdx] as num)
                                            .toInt();
                                      }
                                    }

                                    return GymActiveInput(
                                      key: ValueKey('${setItem.hashCode}_reps'),
                                      value: setItem.reps == 0
                                          ? ""
                                          : setItem.reps.toString(),
                                      label: 'REPS',
                                      placeholder: lastReps != null
                                          ? lastReps.toString()
                                          : "",
                                      lastValue: lastReps?.toString(),
                                      isCompleted:
                                          setItem.isCompleted || !canInteract,
                                      onChanged: (val) {
                                        if (val.trim().isEmpty) {
                                          setItem.reps = 0;
                                        } else {
                                          setItem.reps =
                                              int.tryParse(val) ?? setItem.reps;
                                        }
                                      },
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Complete Checkbox Button
                        InkWell(
                          onTap: canToggle
                              ? () => _handleSetToggle(setIdx)
                              : null,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 50,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isCurrentActive
                                  ? AppColors.primaryContainer.withValues(
                                      alpha: 0.20,
                                    )
                                  : AppColors.surfaceContainerHigh.withValues(
                                      alpha: 0.35,
                                    ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isCurrentActive
                                    ? AppColors.primaryContainer
                                    : AppColors.outlineVariant.withValues(
                                        alpha: 0.2,
                                      ),
                                width: isCurrentActive ? 2.0 : 1.5,
                              ),
                            ),
                            child: Icon(
                              setItem.isCompleted
                                  ? Icons.check
                                  : (isCurrentActive
                                        ? Icons.check
                                        : Icons.lock_outline),
                              color: setItem.isCompleted
                                  ? AppColors.onSurfaceVariant
                                  : (isCurrentActive
                                        ? AppColors.primaryContainer
                                        : AppColors.onSurfaceVariant.withValues(
                                            alpha: 0.3,
                                          )),
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),

            // All done badge
            if (allComplete) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primaryContainer.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: AppColors.primaryContainer,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'EXERCÍCIO CONCLUÍDO!',
                          style: TextStyle(
                            color: AppColors.primaryContainer,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    if (_findNextUncompletedExerciseIndex() == -1)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Todos os exercícios deste treino foram finalizados!',
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderStat(
    String label,
    String value,
    IconData icon, {
    required Color valueColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 10, color: AppColors.onSurfaceVariant),
            const SizedBox(width: 3),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 8,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  void _showRestSettings() {
    showDialog(
      context: context,
      builder: (context) {
        int tempSets = _restBetweenSetsSeconds;
        int tempExercises = _restBetweenExercisesSeconds;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: AppColors.surfaceContainerHigh,
            title: const Text(
              'TEMPO DE DESCANSO',
              style: TextStyle(
                color: AppColors.primary,
                fontFamily: 'Anybody',
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ajuste o tempo de descanso entre séries e entre exercícios.',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                _buildRestRow(
                  label: 'ENTRE SÉRIES',
                  value: tempSets,
                  onChanged: (v) => setDialogState(() => tempSets = v),
                ),
                const SizedBox(height: 20),
                _buildRestRow(
                  label: 'ENTRE EXERCÍCIOS',
                  value: tempExercises,
                  onChanged: (v) => setDialogState(() => tempExercises = v),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'CANCELAR',
                  style: TextStyle(color: AppColors.onSurfaceVariant),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _restBetweenSetsSeconds = tempSets;
                    _restBetweenExercisesSeconds = tempExercises;
                  });
                  _saveRestSettings();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: AppColors.onPrimaryFixed,
                ),
                child: const Text(
                  'APLICAR',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _saveRestSettings() {
    final updatedSheet = GymWorkoutSheet(
      id: widget.sheet.id,
      name: widget.sheet.name,
      exercises: widget.sheet.exercises,
      lastCompleted: widget.sheet.lastCompleted,
      restBetweenSets: _restBetweenSetsSeconds,
      restBetweenExercises: _restBetweenExercisesSeconds,
    );
    GymRepository().updateSheet(updatedSheet);
  }

  void _showEditRestNumberDialog({
    required String title,
    required int currentValue,
    required ValueChanged<int> onSave,
  }) {
    final controller = TextEditingController(text: '$currentValue');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Descanso: $title',
          style: const TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
          decoration: InputDecoration(
            hintText: '0',
            suffixText: 's',
            suffixStyle: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 16,
              color: AppColors.onSurfaceVariant,
            ),
            filled: true,
            fillColor: AppColors.surfaceContainer,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primaryContainer,
                width: 2,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 5 && parsed <= 600) {
                onSave(parsed);
              }
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
            ),
            child: const Text(
              'CONFIRMAR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestRow({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(
            Icons.remove_circle,
            color: AppColors.primaryContainer,
            size: 24,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: value > 15 ? () => onChanged(value - 15) : null,
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: () => _showEditRestNumberDialog(
            title: label,
            currentValue: value,
            onSave: onChanged,
          ),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${value}s',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.edit_outlined,
                  size: 13,
                  color: AppColors.outlineVariant,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(
            Icons.add_circle,
            color: AppColors.primaryContainer,
            size: 24,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: value < 600 ? () => onChanged(value + 15) : null,
        ),
      ],
    );
  }

  Widget _buildNextExerciseLastSetHint() {
    final nextIdx = _targetNextExerciseIndex != -1
        ? _targetNextExerciseIndex
        : _findNextUncompletedExerciseIndex();
    if (nextIdx == -1 || nextIdx >= _exercises.length) {
      return const SizedBox.shrink();
    }
    final next = _exercises[nextIdx];

    // Peso/reps da primeira série: usa o alvo da ficha e, se estiver vazio,
    // recorre ao último registro do exercício.
    final firstSet = next.sets.isNotEmpty ? next.sets.first : null;
    double? firstWeight = firstSet?.weight;
    int? firstReps = firstSet?.reps;
    if (firstWeight == null ||
        firstWeight <= 0 ||
        firstReps == null ||
        firstReps <= 0) {
      final last = _getLastCompletionForExercise(next.exercise.name);
      final weights = last?['weights'] as List<dynamic>? ?? [];
      final reps = last?['repsPerSet'] as List<dynamic>? ?? [];
      if ((firstWeight == null || firstWeight <= 0) && weights.isNotEmpty) {
        firstWeight = (weights.first as num).toDouble();
      }
      if ((firstReps == null || firstReps <= 0) && reps.isNotEmpty) {
        firstReps = (reps.first as num).toInt();
      }
    }

    String formatWeight(double? value) {
      if (value == null || value <= 0) return '--';
      return value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toStringAsFixed(1);
    }

    final setLabel = next.sets.length == 1
        ? '1 série'
        : '${next.sets.length} séries';
    final firstSetLabel =
        '1ª série: ${formatWeight(firstWeight)} kg × ${firstReps ?? '--'} reps';

    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          // Miniatura do exercício (toque para ampliar).
          GestureDetector(
            onTap: () => _showExerciseImageDialog(next.exercise),
            child: Stack(
              children: [
                ExerciseMedia(
                  exercise: next.exercise,
                  width: 84,
                  height: 64,
                  borderRadius: BorderRadius.circular(10),
                  animate: false,
                  showBadge: false,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.zoom_in,
                      size: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstSetLabel,
                  style: const TextStyle(
                    color: AppColors.primaryContainer,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  setLabel,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showExerciseImageDialog(GymExercise exercise) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      exercise.name.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontFamily: 'Anybody',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: AppColors.onSurfaceVariant,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            // Permite pinçar e arrastar para ampliar a imagem.
            InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: ExerciseMedia(
                exercise: exercise,
                width: double.infinity,
                height: 340,
                borderRadius: BorderRadius.circular(16),
                animate: false,
                showBadge: false,
                fit: BoxFit.contain,
              ),
            ),
            if (exercise.description != null &&
                exercise.description!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Text(
                  exercise.description!,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              )
            else
              const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildRestOverlay() {
    final timerMin = _restSecondsRemaining ~/ 60;
    final timerSec = _restSecondsRemaining % 60;
    final timerStr =
        '${timerMin.toString().padLeft(2, '0')}:${timerSec.toString().padLeft(2, '0')}';
    final double progress = _restTotalSeconds > 0
        ? (_restSecondsRemaining / _restTotalSeconds).clamp(0.0, 1.0)
        : 0.0;

    final targetIdx = _targetNextExerciseIndex != -1
        ? _targetNextExerciseIndex
        : _findNextUncompletedExerciseIndex();
    final nextExerciseName = (targetIdx != -1 && targetIdx < _exercises.length)
        ? _exercises[targetIdx].exercise.name.toUpperCase()
        : 'PRÓXIMO EXERCÍCIO';

    return Container(
      key: const ValueKey('restTimerOverlay'),
      color: AppColors.background,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const verticalPadding = 24.0 + 32.0;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - verticalPadding).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Rest label
                    Text(
                      _isRestBetweenExercises
                          ? 'DESCANSO ENTRE EXERCÍCIOS'
                          : 'DESCANSO ENTRE SÉRIES',
                      style: const TextStyle(
                        color: AppColors.primaryContainer,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isRestBetweenExercises
                          ? nextExerciseName
                          : 'PRÓXIMA SÉRIE',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _isRestBetweenExercises
                            ? AppColors.primary
                            : AppColors.onSurfaceVariant,
                        fontFamily: _isRestBetweenExercises ? 'Anybody' : null,
                        fontSize: _isRestBetweenExercises ? 22 : 16,
                        fontWeight: _isRestBetweenExercises
                            ? FontWeight.w900
                            : FontWeight.w500,
                        letterSpacing: _isRestBetweenExercises ? 0.6 : 0,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    if (_isRestBetweenExercises)
                      _buildNextExerciseLastSetHint(),
                    const SizedBox(height: 24),
                    // Large circular timer
                    SizedBox(
                      width: 170,
                      height: 170,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 8,
                              color: AppColors.primaryContainer,
                              backgroundColor: AppColors.surfaceContainerHigh,
                            ),
                          ),
                          Text(
                            timerStr,
                            style: const TextStyle(
                              fontFamily: 'JetBrains Mono',
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'DESCANSO ATIVO',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Time adjustment
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            color: AppColors.onSurfaceVariant,
                            size: 32,
                          ),
                          onPressed: () => _adjustRestTimer(-15),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'AJUSTAR -15s',
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Text(
                          '+15s',
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(
                            Icons.add_circle_outline,
                            color: AppColors.onSurfaceVariant,
                            size: 32,
                          ),
                          onPressed: () => _adjustRestTimer(15),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Skip button
                    ElevatedButton(
                      onPressed: _skipRestTimer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.onPrimaryFixed,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 48,
                          vertical: 16,
                        ),
                      ),
                      child: const Text(
                        'PULAR DESCANSO',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildControlPanel() {
    final nextUncompleted = _findNextUncompletedExerciseIndex();
    final hasUncompleted = nextUncompleted != -1;
    final allDone = _exercises.every((e) => e.sets.every((s) => s.isCompleted));

    // Show next uncompleted exercise or finish button
    if (_isCurrentExerciseComplete && hasUncompleted) {
      final nextEx = _exercises[nextUncompleted];
      return Container(
        padding: const EdgeInsets.all(20),
        color: AppColors.background,
        child: ElevatedButton.icon(
          onPressed: () {
            _isRestBetweenExercises = true;
            _targetNextExerciseIndex = nextUncompleted;
            _startRestTimer(_restBetweenExercisesSeconds);
          },
          icon: const Icon(Icons.timer, color: AppColors.onPrimaryFixed),
          label: Text(
            'DESCANSO (${_restBetweenExercisesSeconds}s) → ${nextEx.exercise.name.toUpperCase()}',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: 0.8,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryContainer,
            foregroundColor: AppColors.onPrimaryFixed,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      color: AppColors.background,
      child: ElevatedButton(
        onPressed: _finishWorkout,
        style: ElevatedButton.styleFrom(
          backgroundColor: allDone
              ? AppColors.primaryContainer
              : AppColors.surfaceContainerHigh,
          foregroundColor: allDone
              ? AppColors.onPrimaryFixed
              : AppColors.onSurfaceVariant,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Text(
          allDone ? 'FINALIZAR TREINO COMPLETO 🎉' : 'FINALIZAR TREINO',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            letterSpacing: 1.0,
          ),
        ),
      ),
    );
  }
}

class GymActiveInput extends StatefulWidget {
  final String value;
  final String label;
  final String placeholder;
  final bool allowDecimal;
  final String? lastValue;
  final bool isCompleted;
  final ValueChanged<String> onChanged;

  const GymActiveInput({
    super.key,
    required this.value,
    required this.label,
    required this.placeholder,
    this.allowDecimal = false,
    this.lastValue,
    required this.isCompleted,
    required this.onChanged,
  });

  @override
  State<GymActiveInput> createState() => _GymActiveInputState();
}

class _GymActiveInputState extends State<GymActiveInput> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode = FocusNode();
  }

  @override
  void didUpdateWidget(covariant GymActiveInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      // Prevent resetting the controller text if the user is currently editing it
      if (!_focusNode.hasFocus) {
        _controller.text = widget.value;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: TextFormField(
        controller: _controller,
        focusNode: _focusNode,
        enabled: !widget.isCompleted,
        keyboardType: TextInputType.numberWithOptions(
          decimal: widget.allowDecimal,
        ),
        inputFormatters: [
          TextInputFormatter.withFunction((oldValue, newValue) {
            final text = newValue.text;
            final valid =
                text.isEmpty ||
                (widget.allowDecimal
                    ? RegExp(r'^\d+(\.\d*)?$').hasMatch(text) &&
                          (double.tryParse(text)?.isFinite ?? false)
                    : RegExp(r'^\d+$').hasMatch(text) &&
                          int.tryParse(text) != null);
            setState(() {
              _inputError = valid
                  ? null
                  : widget.allowDecimal
                  ? 'Use ponto: 12.5'
                  : 'Use apenas inteiros';
            });
            if (!valid) HapticFeedback.selectionClick();
            return valid ? newValue : oldValue;
          }),
        ],
        textInputAction: TextInputAction.done,
        onTapOutside: (_) => _focusNode.unfocus(),
        onFieldSubmitted: (_) => _focusNode.unfocus(),
        onChanged: widget.onChanged,
        scrollPadding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 120,
        ),
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 16, // Increased from 14 to 16 for better visibility
          fontWeight: FontWeight.bold,
          color: widget.isCompleted
              ? AppColors.onSurfaceVariant.withValues(alpha: 0.5)
              : AppColors.primaryContainer, // Glowing green text when active
        ),
        decoration: InputDecoration(
          isDense: true,
          errorText: _inputError,
          helperText: widget.allowDecimal ? 'Decimal: 12.5' : null,
          labelText: widget.lastValue != null
              ? '${widget.label} (últ: ${widget.lastValue})'
              : widget.label,
          labelStyle: TextStyle(
            color: widget.isCompleted
                ? AppColors.onSurfaceVariant.withValues(alpha: 0.3)
                : AppColors.primaryContainer,
            fontSize: 11, // Increased from 9 to 11 for readability
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 10,
          ),
          hintText: widget.placeholder,
          hintStyle: TextStyle(
            color: AppColors.onSurfaceVariant.withValues(alpha: 0.3),
            fontSize: 16, // Increased from 14 to 16
            fontWeight: FontWeight.bold,
            fontFamily: 'JetBrains Mono',
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.primaryContainer,
              width: 2.0,
            ), // Glowing border on focus
            borderRadius: BorderRadius.circular(10),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.outlineVariant,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          disabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: AppColors.outlineVariant.withValues(alpha: 0.2),
              width: 1.2,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          filled: true,
          fillColor: widget.isCompleted
              ? AppColors.surfaceContainerLow.withValues(alpha: 0.4)
              : AppColors
                    .background, // Cut-out dark background for high contrast
        ),
      ),
    );
  }
}
