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
import '../../services/ai_coach_service.dart';
import '../../repositories/workout_repository.dart';
import '../corrida_ativa/workout_completed_screen.dart';
import 'widgets/exercise_detail_dialog.dart';
import 'widgets/exercise_media.dart';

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

  // Tracks which exercises had at least one completed set this session
  final Set<String> _exercisesWithCompletion = {};

  // Workout timer pause state
  bool _isWorkoutPaused = false;

  // AI coach service for progression advice
  late final AiCoachService _aiCoach;
  String? _currentAiHint;

  // Current exercise index (one exercise per screen)
  int _currentExerciseIndex = 0;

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

    _aiCoach = AiCoachService();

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
        _isRestBetweenExercises = justCompletedExercise && !_isLastExercise;
        final restSeconds = _isRestBetweenExercises
            ? _restBetweenExercisesSeconds
            : _restBetweenSetsSeconds;
        _startRestTimer(restSeconds);

        // If the entire exercise is done, kick off an async AI check for
        // next-session progression advice (non-blocking).
        if (justCompletedExercise) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _maybeFetchAndSetAiHint();
          });
        }
      } else {
        HapticFeedback.lightImpact();
      }
    });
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
        final nextName = _currentExerciseIndex + 1 < _exercises.length
            ? _exercises[_currentExerciseIndex + 1].exercise.name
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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _goToNextExercise();
        }
      });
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
      if (_isCurrentExerciseComplete && !_isLastExercise) {
        _goToNextExercise();
      }
    });
  }

  void _goToNextExercise() {
    if (_currentExerciseIndex < _exercises.length - 1) {
      HapticFeedback.selectionClick();
      setState(() {
        _currentExerciseIndex++;
      });
    }
  }

  void _goToPreviousExercise() {
    if (_currentExerciseIndex > 0) {
      HapticFeedback.selectionClick();
      setState(() {
        _currentExerciseIndex--;
      });
    }
  }

  bool get _isLastExercise => _currentExerciseIndex >= _exercises.length - 1;
  bool get _isFirstExercise => _currentExerciseIndex <= 0;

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
    if (_wasModified) {
      final keepChanges = await _showSaveChangesDialog();
      if (keepChanges != null && !keepChanges) {
        // Revert to original exercises (but keep the workout session data for stats)
        exercisesToSave = _originalExercises
            .map(
              (ex) => GymWorkoutExercise(
                exercise: ex.exercise,
                sets: ex.sets
                    .map(
                      (s) => GymSet(reps: 0, weight: 0.0, isCompleted: false),
                    )
                    .toList(),
              ),
            )
            .toList();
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

    // Save completed session to training history for AI analysis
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
      // Show AI-powered next-workout suggestion
      _showAiPostWorkoutSummary();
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
        appBar: AppBar(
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
                  if (_wasModified)
                    IconButton(
                      icon: const Icon(
                        Icons.undo,
                        color: AppColors.onSurfaceVariant,
                      ),
                      tooltip: 'Desfazer alterações',
                      onPressed: _revertToOriginal,
                    ),
                  IconButton(
                    icon: const Icon(
                      Icons.add,
                      color: AppColors.primaryContainer,
                    ),
                    tooltip: 'Adicionar exercício',
                    onPressed: _addExercise,
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert,
                      color: AppColors.onSurfaceVariant,
                    ),
                    tooltip: 'Mais opções',
                    onSelected: (value) {
                      if (value == 'remove_exercise') {
                        _showRemoveExerciseDialog();
                      } else if (value == 'replace_exercise') {
                        _showReplaceExercisePicker();
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'remove_exercise',
                        child: Text('Remover exercício atual'),
                      ),
                      const PopupMenuItem(
                        value: 'replace_exercise',
                        child: Text('Substituir exercício'),
                      ),
                    ],
                  ),
                ],
        ),
        body: Stack(
          children: [
            Column(
              children: [
                // Timer & Volume Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 20,
                  ),
                  color: AppColors.surfaceContainerLow,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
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
                        'SÉRIES',
                        '$completedSetsCount/$totalSetsCount',
                        Icons.done_all_rounded,
                        valueColor: AppColors.primaryContainer,
                      ),
                      _buildHeaderStat(
                        'VOLUME',
                        '${_calculateTotalVolume().toStringAsFixed(0)} kg',
                        Icons.fitness_center_rounded,
                        valueColor: Colors.amberAccent,
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.timer_outlined,
                          color: AppColors.onSurfaceVariant,
                          size: 20,
                        ),
                        onPressed: _showRestSettings,
                        tooltip: 'Ajustar descanso',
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

                // Page indicator + Navigation
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _isFirstExercise
                            ? null
                            : _goToPreviousExercise,
                        icon: const Icon(Icons.chevron_left, size: 28),
                        color: AppColors.primaryContainer,
                        disabledColor: AppColors.outlineVariant.withValues(
                          alpha: 0.3,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'EXERCÍCIO ${_currentExerciseIndex + 1} DE ${_exercises.length}',
                        style: const TextStyle(
                          fontFamily: 'Anybody',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryContainer,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _isLastExercise ? null : _goToNextExercise,
                        icon: const Icon(Icons.chevron_right, size: 28),
                        color: AppColors.primaryContainer,
                        disabledColor: AppColors.outlineVariant.withValues(
                          alpha: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),

                // Dots Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_exercises.length, (i) {
                    final isActive = i == _currentExerciseIndex;
                    final isDone = _exercises[i].sets.every(
                      (s) => s.isCompleted,
                    );
                    return Container(
                      width: isActive ? 10 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: isActive
                            ? AppColors.primaryContainer
                            : (isDone
                                  ? AppColors.primaryContainer.withValues(
                                      alpha: 0.4,
                                    )
                                  : AppColors.outlineVariant.withValues(
                                      alpha: 0.3,
                                    )),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                if (_currentExerciseIndex + 1 < _exercises.length)
                  _buildNextExercisePreview(),

                // Exercise display (with smooth animated slide and fade switcher)
                Builder(
                  builder: (context) {
                    final bool isKeyboardOpen =
                        MediaQuery.of(context).viewInsets.bottom > 0;
                    return Expanded(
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
                          padding: EdgeInsets.only(
                            left: 16,
                            right: 16,
                            top: 16,
                            bottom: isKeyboardOpen
                                ? 140
                                : 80, // Extra bottom padding when keyboard is open
                          ),
                          child: _buildExerciseCard(
                            _exercises[_currentExerciseIndex],
                            _currentExerciseIndex,
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // Bottom control panel (only when rest timer is NOT active and keyboard is NOT open)
                Builder(
                  builder: (context) {
                    final bool isKeyboardOpen =
                        MediaQuery.of(context).viewInsets.bottom > 0;
                    if (!_isRestTimerActive && !isKeyboardOpen) {
                      return _buildControlPanel();
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),

            // Full-screen rest timer overlay
            if (_isRestTimerActive) _buildRestOverlay(),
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

  void _addSet(int exIdx) {
    setState(() {
      _wasModified = true;
      _exercises[exIdx].sets.add(
        GymSet(reps: 0, weight: 0.0, isCompleted: false),
      );
    });
  }

  void _removeSet(int exIdx) {
    final sets = _exercises[exIdx].sets;
    if (sets.length <= 1) return;
    // Don't allow removing sets after the current incomplete one
    final completedCount = sets.takeWhile((s) => s.isCompleted).length;
    if (sets.length - 1 > completedCount) {
      setState(() {
        _wasModified = true;
        sets.removeLast();
      });
    }
  }

  void _addExercise() async {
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

    final result = await showModalBottomSheet<GymExercise>(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: available.length,
                itemBuilder: (_, i) {
                  final e = available[i];
                  return ListTile(
                    title: Text(
                      e.name,
                      style: const TextStyle(color: AppColors.primary),
                    ),
                    subtitle: Text(
                      '${e.muscleGroup} • ${e.equipment}',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant.withValues(
                          alpha: 0.6,
                        ),
                        fontSize: 12,
                      ),
                    ),
                    onTap: () => Navigator.pop(ctx, e),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _wasModified = true;
        final newSets = List<GymSet>.generate(
          3,
          (i) => GymSet(reps: 10, weight: 0.0, isCompleted: false),
        );
        _exercises.add(GymWorkoutExercise(exercise: result, sets: newSets));
      });
    }
  }

  void _removeExercise(int exIdx) {
    setState(() {
      _wasModified = true;
      _exercises.removeAt(exIdx);
      if (_currentExerciseIndex >= _exercises.length) {
        _currentExerciseIndex = _exercises.length - 1;
      }
    });
  }

  Future<bool?> _showSaveChangesDialog() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Salvar Alterações',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Você adicionou, removeu ou modificou exercícios. Deseja salvar estas alterações na ficha?',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'DESCARTAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
            ),
            child: const Text(
              'SALVAR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showReplaceExercisePicker() async {
    final allExercises = GymRepository().getAllExercises();
    final currentEx = _exercises[_currentExerciseIndex];
    // Filter by same muscle group to keep the replacement meaningful
    final sameGroup = allExercises
        .where(
          (e) =>
              e.id != currentEx.exercise.id &&
              e.muscleGroup == currentEx.exercise.muscleGroup,
        )
        .toList();
    // Fallback to all exercises if none in same group
    final available = sameGroup.isNotEmpty
        ? sameGroup
        : allExercises.where((e) => e.id != currentEx.exercise.id).toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nenhum outro exercício disponível.'),
          backgroundColor: AppColors.primaryContainer,
        ),
      );
      return;
    }

    final result = await showModalBottomSheet<GymExercise>(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            // AI Suggestion header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.primaryContainer.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    color: AppColors.primaryContainer,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Sugestão da IA (mesmo grupo muscular)',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final aiSuggestion = await _aiCoach
                          .getExerciseSubstitution(
                            originalExercise: currentEx.exercise.name,
                            muscleGroup: currentEx.exercise.muscleGroup,
                            equipment: currentEx.exercise.equipment,
                            difficulty: currentEx.exercise.difficulty,
                          );
                      if (aiSuggestion != null && ctx.mounted) {
                        // Try to find the suggested exercise in available list
                        final match = available.firstWhere(
                          (e) =>
                              e.name.toLowerCase().contains(
                                aiSuggestion.split('\n').first.toLowerCase(),
                              ) ||
                              aiSuggestion.toLowerCase().contains(
                                e.name.toLowerCase(),
                              ),
                          orElse: () => available.first,
                        );
                        Navigator.pop(ctx, match);
                      } else if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Não foi possível obter sugestão da IA.',
                            ),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
                    child: const Text(
                      'BUSCAR',
                      style: TextStyle(
                        color: AppColors.primaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: available.length,
                itemBuilder: (_, i) {
                  final e = available[i];
                  return ListTile(
                    title: Text(
                      e.name,
                      style: const TextStyle(color: AppColors.primary),
                    ),
                    subtitle: Text(
                      '${e.muscleGroup} • ${e.equipment}',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant.withValues(
                          alpha: 0.6,
                        ),
                        fontSize: 12,
                      ),
                    ),
                    onTap: () => Navigator.pop(ctx, e),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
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
        _exercises[_currentExerciseIndex] = GymWorkoutExercise(
          exercise: result,
          sets: newSets,
        );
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

  /// Fetches AI-powered progression tips for completed exercises and
  /// shows them as a consolidated post-workout summary.
  /// Uses the 9router proxy with Combo-free model.
  /// Intelligently decides whether to fetch AI progression advice at the
  /// end of an exercise. Only triggers when progression signals are strong:
  ///   - All sets completed with the heaviest weight matching or exceeding the last set
  ///   - All sets hit or exceeded the target rep range top
  ///   - User completed all sets with increasing or stable weight (no drop-off)
  ///
  /// When triggered, the hint appears in the rest overlay as a floating
  /// "Dica do coach" banner.
  Future<void> _maybeFetchAndSetAiHint() async {
    final ex = _exercises[_currentExerciseIndex];
    final completedSets = ex.sets.where((s) => s.isCompleted).toList();
    if (completedSets.length < 2) return;

    final targetSet = widget.sheet.exercises[_currentExerciseIndex].sets
        .firstWhere((s) => s.isCompleted || true, orElse: () => ex.sets.first);
    final targetReps = targetSet.reps;
    final targetWeight = targetSet.weight;

    // Detect progression signals
    final heaviest = completedSets
        .map((s) => s.weight)
        .reduce((a, b) => a > b ? a : b);
    final avgReps =
        completedSets.map((s) => s.reps).reduce((a, b) => a + b) /
        completedSets.length;
    final lastSet = completedSets.last;

    final bool hitRepsCeiling =
        avgReps >= targetReps && lastSet.reps >= targetReps;
    final bool maintainedWeight = !completedSets
        .skip(1)
        .any((s) => s.weight < heaviest * 0.9);
    final bool exceededLastSession =
        targetWeight > 0 && heaviest >= targetWeight;

    // Skip if no progression signal — no need to ping the API every time.
    if (!hitRepsCeiling && !maintainedWeight && !exceededLastSession) return;

    // Build a focused prompt for this exercise only
    final buffer = StringBuffer();
    for (int i = 0; i < completedSets.length; i++) {
      final s = completedSets[i];
      buffer.writeln(
        'Série ${i + 1}: ${s.weight.toStringAsFixed(1)}kg x ${s.reps} reps',
      );
    }

    final prompt =
        '''
Você é um personal trainer experiente. O atleta acabou de completar todas as séries de ${ex.exercise.name}.
Objetivo de reps: $targetReps. Carga base do plano: ${targetWeight.toStringAsFixed(1)}kg.

Dados da sessão atual:
$buffer

Histórico: ${_aiCoach.getHistoryForExercise(ex.exercise.name)}'

Com base na análise evolutiva (todas as séries, padrão de carga e reps), qual é a melhor recomendação para a PRÓXIMA SESSÃO de ${ex.exercise.name}?
Seja específico: aumentar apenas a última série, reduzir carga, aumentar todas as séries, ou diminuir repetições?
Máximo 1 frase prática. Sem emojis.''';

    final advice = await _aiCoach.getRawAdvice(prompt);
    if (advice != null && advice.isNotEmpty && mounted) {
      setState(() {
        _currentAiHint = advice;
      });
    }
  }

  Widget _buildAiHintBanner(String hint) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryContainer.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.psychology, color: AppColors.primaryContainer, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              hint,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => setState(() => _currentAiHint = null),
            child: Icon(
              Icons.close,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
              size: 16,
            ),
          ),
        ],
      ),
    );
  }

  void _showAiPostWorkoutSummary() {
    final completedExercises = _exercises
        .where((ex) => ex.sets.any((s) => s.isCompleted))
        .toList();
    if (completedExercises.isEmpty) return;

    // Build the prompt context from completed sets
    final buffer = StringBuffer();
    for (final ex in completedExercises) {
      final completedSets = ex.sets.where((s) => s.isCompleted).toList();
      final heaviest = completedSets
          .map((s) => s.weight)
          .reduce((a, b) => a > b ? a : b);
      buffer.writeln(
        '${ex.exercise.name} (${ex.exercise.muscleGroup}, ${ex.exercise.equipment}): '
        '${completedSets.length} séries, pico ${heaviest.toStringAsFixed(1)}kg x ${_repsAtWeight(completedSets, heaviest)}, '
        'última ${completedSets.last.weight.toStringAsFixed(1)}kg x ${completedSets.last.reps} reps.',
      );
    }

    final prompt =
        '''
Você é um personal trainer experiente de 12 anos. Este usuário acabou de finalizar um treino de academia. Analise os dados abaixo e forneça uma dica específica de progressão para ele aplicar no próximo treino. Seja direto (máximo 2 frases), sem emojis, sem markdown.

Resultados do treino de hoje:
${buffer.toString()}

Dica de progressão:''';

    // Make the API call asynchronously (won't block the navigation)
    _aiCoach.getRawAdvice(prompt).then((advice) {
      if (advice != null && advice.isNotEmpty && mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceContainerHigh,
            title: const Row(
              children: [
                Icon(
                  Icons.psychology,
                  color: AppColors.primaryContainer,
                  size: 22,
                ),
                SizedBox(width: 8),
                Text(
                  'Dica do seu coach',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontFamily: 'Anybody',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Text(
              advice,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'OK',
                  style: TextStyle(
                    color: AppColors.primaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      }
    });
  }

  void _revertToOriginal() {
    setState(() {
      _exercises.clear();
      _exercises.addAll(
        _originalExercises.map(
          (ex) => GymWorkoutExercise(
            exercise: ex.exercise,
            sets: ex.sets
                .map((s) => GymSet(reps: 0, weight: 0.0, isCompleted: false))
                .toList(),
          ),
        ),
      );
      _wasModified = false;
      _currentExerciseIndex = 0;
    });
  }

  int _repsAtWeight(List<GymSet> sets, double weight) {
    for (final s in sets) {
      if ((s.weight - weight).abs() < 0.05) return s.reps;
    }
    return sets.last.reps;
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
                        ? () => _removeSet(exIdx)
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
                    onPressed: () => _addSet(exIdx),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Adicionar série',
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            ExerciseMedia(exercise: ex.exercise, height: 190),
            const SizedBox(height: 16),

            // Exercise Name & Type
            Text(
              ex.exercise.name.toUpperCase(),
              style: const TextStyle(
                fontFamily: 'Anybody',
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              ex.exercise.type == 'calisthenics'
                  ? 'CALISTENIA • PESO CORPORAL'
                  : 'MUSCULAÇÃO • CARGA',
              style: TextStyle(
                color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 12),

            // Current Exercise Set Progress Dots
            Row(
              children: List.generate(ex.sets.length, (sIdx) {
                final done = ex.sets[sIdx].isCompleted;
                return Container(
                  margin: const EdgeInsets.only(right: 6),
                  width: 20,
                  height: 4,
                  decoration: BoxDecoration(
                    color: done
                        ? AppColors.primaryContainer
                        : AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              }),
            ),
            const Divider(height: 24, color: AppColors.outlineVariant),

            // Sets List Header Row
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
              child: Row(
                children: [
                  const SizedBox(
                    width: 28,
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
                    width: 38,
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
              final bool canInteract = !setItem.isCompleted && isNextAvailable;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    // Set indicator badge
                    Container(
                      width: 28,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: setItem.isCompleted
                            ? AppColors.primaryContainer.withValues(alpha: 0.2)
                            : (canInteract
                                  ? AppColors.surfaceContainerHigh
                                  : AppColors.surfaceContainerHigh.withValues(
                                      alpha: 0.5,
                                    )),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${setIdx + 1}',
                        style: TextStyle(
                          color: setItem.isCompleted
                              ? AppColors.primaryContainer
                              : AppColors.onSurfaceVariant,
                          fontSize: 12,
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
                                final lastComp = _getLastCompletionForExercise(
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
                                  key: ValueKey('${setItem.hashCode}_weight'),
                                  value: setItem.weight == 0.0
                                      ? ""
                                      : (setItem.weight ==
                                                setItem.weight.roundToDouble()
                                            ? setItem.weight.toInt().toString()
                                            : setItem.weight.toStringAsFixed(
                                                1,
                                              )),
                                  label: 'KG',
                                  placeholder: lastWeight != null
                                      ? (lastWeight ==
                                                lastWeight.roundToDouble()
                                            ? lastWeight.toInt().toString()
                                            : lastWeight.toStringAsFixed(1))
                                      : "", // se nunca tiver nada deve começar sem nenhum numero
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
                                // Check last completion details for the current exercise
                                final lastComp = _getLastCompletionForExercise(
                                  ex.exercise.name,
                                );
                                int? lastReps;
                                if (lastComp != null) {
                                  final List<dynamic> reps =
                                      lastComp['repsPerSet'] ?? [];
                                  if (setIdx < reps.length) {
                                    lastReps = (reps[setIdx] as num).toInt();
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
                                      : "", // se nunca tiver nada deve começar sem nenhum numero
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
                      onTap: canInteract
                          ? () => _toggleSetCompletion(setIdx)
                          : null,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: setItem.isCompleted
                              ? AppColors.primaryContainer
                              : (canInteract
                                    ? AppColors.surfaceContainerHigh
                                    : AppColors.surfaceContainerHigh.withValues(
                                        alpha: 0.4,
                                      )),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: setItem.isCompleted
                                ? AppColors.primaryContainer
                                : (canInteract
                                      ? AppColors.outlineVariant
                                      : AppColors.outlineVariant.withValues(
                                          alpha: 0.2,
                                        )),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          setItem.isCompleted
                              ? Icons.check
                              : (canInteract
                                    ? Icons.check
                                    : Icons.lock_outline),
                          color: setItem.isCompleted
                              ? AppColors.onPrimaryFixed
                              : (canInteract
                                    ? AppColors.onSurfaceVariant
                                    : AppColors.onSurfaceVariant.withValues(
                                        alpha: 0.3,
                                      )),
                          size: 18,
                        ),
                      ),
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
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: AppColors.primaryContainer,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'EXERCÍCIO CONCLUÍDO',
                        style: TextStyle(
                          color: AppColors.primaryContainer,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            // Rest time quick controls
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        color: AppColors.primaryContainer,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'DESCANSO',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: _showRestSettings,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withValues(
                              alpha: 0.15,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'AJUSTAR',
                            style: TextStyle(
                              color: AppColors.primaryContainer,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMiniRestControl(
                          label: 'SÉRIES',
                          value: _restBetweenSetsSeconds,
                          onDecrement: () {
                            if (_restBetweenSetsSeconds > 15) {
                              setState(() => _restBetweenSetsSeconds -= 15);
                              _saveRestSettings();
                            }
                          },
                          onIncrement: () {
                            if (_restBetweenSetsSeconds < 300) {
                              setState(() => _restBetweenSetsSeconds += 15);
                              _saveRestSettings();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMiniRestControl(
                          label: 'EXERCÍCIOS',
                          value: _restBetweenExercisesSeconds,
                          onDecrement: () {
                            if (_restBetweenExercisesSeconds > 15) {
                              setState(
                                () => _restBetweenExercisesSeconds -= 15,
                              );
                              _saveRestSettings();
                            }
                          },
                          onIncrement: () {
                            if (_restBetweenExercisesSeconds < 300) {
                              setState(
                                () => _restBetweenExercisesSeconds += 15,
                              );
                              _saveRestSettings();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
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
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: AppColors.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 20,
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
        SizedBox(
          width: 48,
          child: Text(
            '${value}s',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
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
          onPressed: value < 300 ? () => onChanged(value + 15) : null,
        ),
      ],
    );
  }

  Widget _buildNextExercisePreview() {
    final next = _exercises[_currentExerciseIndex + 1];
    final last = _getLastCompletionForExercise(next.exercise.name);
    String? lastWeight;
    String? lastReps;
    if (last != null) {
      final weights = last['weights'] as List<dynamic>? ?? [];
      final reps = last['repsPerSet'] as List<dynamic>? ?? [];
      if (weights.isNotEmpty) lastWeight = weights.first.toString();
      if (reps.isNotEmpty) lastReps = reps.first.toString();
    }
    final setLabel = next.sets.length == 1
        ? '1 série'
        : '${next.sets.length} séries';
    String? firstSetWeight;
    if (next.sets.isNotEmpty && next.sets.first.weight > 0) {
      final w = next.sets.first.weight;
      firstSetWeight = w == w.roundToDouble()
          ? w.toInt().toString()
          : w.toStringAsFixed(1);
    }
    final subtitle = <String>[];
    if (lastWeight != null || lastReps != null) {
      subtitle.add('Último: ${lastWeight ?? '-'} kg • ${lastReps ?? '-'} reps');
    }
    subtitle.add(setLabel);
    if (firstSetWeight != null) subtitle.add('$firstSetWeight kg');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          ExerciseMedia(
            exercise: next.exercise,
            width: 74,
            height: 62,
            animate: false,
            showBadge: false,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Próximo: ${next.exercise.name.toUpperCase()}',
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Anybody',
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle.join(' • '),
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withValues(alpha: 0.7),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextExerciseLastSetHint() {
    final next = _exercises[_currentExerciseIndex + 1];
    final setLabel = next.sets.length == 1
        ? '1 série'
        : '${next.sets.length} séries';
    String? firstSetWeight;
    if (next.sets.isNotEmpty && next.sets.first.weight > 0) {
      final w = next.sets.first.weight;
      firstSetWeight = w == w.roundToDouble()
          ? w.toInt().toString()
          : w.toStringAsFixed(1);
    }
    final lines = <String>[setLabel];
    if (firstSetWeight != null) lines.add('${firstSetWeight}kg');
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
      ),
      child: Text(
        lines.join(' • '),
        style: TextStyle(
          color: AppColors.primaryContainer,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        textAlign: TextAlign.center,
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

    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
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
                    ? _exercises[_currentExerciseIndex + 1].exercise.name
                          .toUpperCase()
                    : 'PRÓXIMA SÉRIE',
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ExerciseMedia(
                exercise: _isRestBetweenExercises
                    ? _exercises[_currentExerciseIndex + 1].exercise
                    : _exercises[_currentExerciseIndex].exercise,
                height: _isRestBetweenExercises ? 190 : 150,
              ),
              if (_isRestBetweenExercises) _buildNextExerciseLastSetHint(),
              if (_currentAiHint != null) ...[
                const SizedBox(height: 12),
                _buildAiHintBanner(_currentAiHint!),
              ],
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
      ),
    );
  }

  Widget _buildMiniRestControl({
    required String label,
    required int value,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onDecrement,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(
              Icons.remove,
              size: 12,
              color: AppColors.primaryContainer,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '${value}s',
          style: const TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: onIncrement,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(
              Icons.add,
              size: 12,
              color: AppColors.primaryContainer,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildControlPanel() {
    // Show next exercise or finish button
    if (_isCurrentExerciseComplete && !_isLastExercise) {
      return Container(
        padding: const EdgeInsets.all(20),
        color: AppColors.background,
        child: ElevatedButton.icon(
          onPressed: () {
            _isRestBetweenExercises = true;
            _startRestTimer(_restBetweenExercisesSeconds);
          },
          icon: const Icon(Icons.timer, color: AppColors.onPrimaryFixed),
          label: Text(
            'DESCANSO (${_restBetweenExercisesSeconds}s) → PRÓXIMO',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              letterSpacing: 1.0,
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
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: AppColors.onPrimaryFixed,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: const Text(
          'FINALIZAR TREINO',
          style: TextStyle(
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
  final String? lastValue;
  final bool isCompleted;
  final ValueChanged<String> onChanged;

  const GymActiveInput({
    super.key,
    required this.value,
    required this.label,
    required this.placeholder,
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
    return SizedBox(
      height: 56, // Increased from 42 to 56 for standard premium height
      child: TextFormField(
        controller: _controller,
        focusNode: _focusNode,
        enabled: !widget.isCompleted,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
