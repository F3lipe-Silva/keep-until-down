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
import '../../repositories/workout_repository.dart';
import '../corrida_ativa/workout_completed_screen.dart';
import 'widgets/exercise_detail_dialog.dart';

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

  // Tracks which exercises had at least one completed set this session
  final Set<String> _exercisesWithCompletion = {};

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

    // Deep copy exercises/sets (initialize values to 0 / 0.0 so they start empty and show placeholder/hover)
    for (var ex in widget.sheet.exercises) {
      final copiedSets = ex.sets.map((s) => GymSet(reps: 0, weight: 0.0, isCompleted: false)).toList();
      _exercises.add(GymWorkoutExercise(exercise: ex.exercise, sets: copiedSets));
    }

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
        final lastComp = _getLastCompletionForExercise(_exercises[_currentExerciseIndex].exercise.name);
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
          final targetSet = widget.sheet.exercises[_currentExerciseIndex].sets[setIndex];
          fallbackWeight = targetSet.weight;
        }
        if (fallbackReps == 0) {
          final targetSet = widget.sheet.exercises[_currentExerciseIndex].sets[setIndex];
          fallbackReps = targetSet.reps;
        }

        if (setItem.weight == 0.0) {
          setItem.weight = fallbackWeight;
        }
        if (setItem.reps == 0) {
          setItem.reps = fallbackReps;
        }

        _exercisesWithCompletion.add(_exercises[_currentExerciseIndex].exercise.id);
        Vibration.vibrate(duration: 50);

        final justCompletedExercise = _isCurrentExerciseComplete;
        _isRestBetweenExercises = justCompletedExercise && !_isLastExercise;
        final restSeconds = _isRestBetweenExercises ? _restBetweenExercisesSeconds : _restBetweenSetsSeconds;
        _startRestTimer(restSeconds);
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
        await _tts.speak("Descanso concluído! Próximo exercício.");
      } else {
        await _tts.speak("Descanso concluído! Prepare-se para a próxima série.");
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
      _restSecondsRemaining = (_restSecondsRemaining + deltaSeconds).clamp(0, 999);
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

    // Save only exercises that had at least one completed set
    final updatedExercises = widget.sheet.exercises.map((original) {
      final modified = _exercises.firstWhere(
        (e) => e.exercise.id == original.exercise.id,
        orElse: () => original,
      );
      final hadCompletion = modified.sets.any((s) => s.isCompleted);
      if (hadCompletion) {
        return GymWorkoutExercise(
          exercise: original.exercise,
          sets: modified.sets.map((s) => GymSet(reps: s.reps, weight: s.weight, isCompleted: false)).toList(),
        );
      }
      return original;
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

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => WorkoutCompletedScreen(workout: workout)),
      );
    }
  }

  Future<bool> _onWillPop() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text('Abandonar Treino', style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody')),
        content: const Text('Deseja realmente abandonar o treino atual? Seus dados não serão salvos.', style: TextStyle(color: AppColors.onSurfaceVariant)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('ABANDONAR', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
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
            style: const TextStyle(fontFamily: 'Anybody', fontWeight: FontWeight.w900, color: AppColors.primaryContainer, fontSize: 16),
          ),
        ),
        body: Stack(
          children: [
            Column(
              children: [
                // Timer & Volume Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                  color: AppColors.surfaceContainerLow,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildHeaderStat(
                        'TEMPO',
                        elapsedTimeStr,
                        Icons.timer_outlined,
                        valueColor: AppColors.primary,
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
                        icon: const Icon(Icons.timer_outlined, color: AppColors.onSurfaceVariant, size: 20),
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
                          colors: [AppColors.primary, AppColors.primaryContainer],
                        ),
                      ),
                    ),
                  ),
                ),

                // Page indicator + Navigation
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _isFirstExercise ? null : _goToPreviousExercise,
                        icon: const Icon(Icons.chevron_left, size: 28),
                        color: AppColors.primaryContainer,
                        disabledColor: AppColors.outlineVariant.withValues(alpha: 0.3),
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
                    disabledColor: AppColors.outlineVariant.withValues(alpha: 0.3),
                  ),
                    ],
                  ),
                ),

                // Dots Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_exercises.length, (i) {
                    final isActive = i == _currentExerciseIndex;
                    final isDone = _exercises[i].sets.every((s) => s.isCompleted);
                    return Container(
                      width: isActive ? 10 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: isActive
                            ? AppColors.primaryContainer
                            : (isDone
                                ? AppColors.primaryContainer.withValues(alpha: 0.4)
                                : AppColors.outlineVariant.withValues(alpha: 0.3)),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),

                // Exercise display (with smooth animated slide and fade switcher)
                Builder(builder: (context) {
                  final bool isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
                  return Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (Widget child, Animation<double> animation) {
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
                          bottom: isKeyboardOpen ? 140 : 80, // Extra bottom padding when keyboard is open
                        ),
                        child: _buildExerciseCard(_exercises[_currentExerciseIndex], _currentExerciseIndex),
                      ),
                    ),
                  );
                }),

                // Bottom control panel (only when rest timer is NOT active and keyboard is NOT open)
                Builder(builder: (context) {
                  final bool isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
                  if (!_isRestTimerActive && !isKeyboardOpen) {
                    return _buildControlPanel();
                  }
                  return const SizedBox.shrink();
                }),
              ],
            ),

            // Full-screen rest timer overlay
            if (_isRestTimerActive) _buildRestOverlay(),
          ],
        ),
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
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(alpha: 0.15),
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
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.15)),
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
                  icon: const Icon(Icons.info_outline, color: AppColors.primaryContainer, size: 22),
                  onPressed: () => showExerciseDetailSheet(context, ex.exercise),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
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
              ex.exercise.type == 'calisthenics' ? 'CALISTENIA • PESO CORPORAL' : 'MUSCULAÇÃO • CARGA',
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
                    color: done ? AppColors.primaryContainer : AppColors.surfaceContainerHigh,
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
              final bool isNextAvailable = setIdx == 0 || ex.sets.take(setIdx).every((s) => s.isCompleted);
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
                            : (canInteract ? AppColors.surfaceContainerHigh : AppColors.surfaceContainerHigh.withValues(alpha: 0.5)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${setIdx + 1}',
                        style: TextStyle(
                          color: setItem.isCompleted ? AppColors.primaryContainer : AppColors.onSurfaceVariant,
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
                          Expanded(child: Builder(builder: (context) {
                            final lastComp = _getLastCompletionForExercise(ex.exercise.name);
                            double? lastWeight;
                            if (lastComp != null) {
                              final List<dynamic> weights = lastComp['weights'] ?? [];
                              if (setIdx < weights.length) {
                                lastWeight = (weights[setIdx] as num).toDouble();
                              }
                            }

                            return GymActiveInput(
                              key: ValueKey('${setItem.hashCode}_weight'),
                              value: setItem.weight == 0.0
                                  ? ""
                                  : (setItem.weight == setItem.weight.roundToDouble() 
                                      ? setItem.weight.toInt().toString() 
                                      : setItem.weight.toStringAsFixed(1)),
                              label: 'KG',
                              placeholder: lastWeight != null
                                  ? (lastWeight == lastWeight.roundToDouble()
                                      ? lastWeight.toInt().toString()
                                      : lastWeight.toStringAsFixed(1))
                                  : "", // se nunca tiver nada deve começar sem nenhum numero
                              lastValue: lastWeight != null
                                  ? (lastWeight == lastWeight.roundToDouble()
                                      ? lastWeight.toInt().toString()
                                      : lastWeight.toStringAsFixed(1))
                                  : null,
                              isCompleted: setItem.isCompleted || !canInteract,
                              onChanged: (val) {
                                if (val.trim().isEmpty) {
                                  setItem.weight = 0.0;
                                } else {
                                  setItem.weight = double.tryParse(val) ?? setItem.weight;
                                }
                              },
                            );
                          })),
                          const SizedBox(width: 8),
                          // Edit target reps
                          Expanded(child: Builder(builder: (context) {
                            // Check last completion details for the current exercise
                            final lastComp = _getLastCompletionForExercise(ex.exercise.name);
                            int? lastReps;
                            if (lastComp != null) {
                              final List<dynamic> reps = lastComp['repsPerSet'] ?? [];
                              if (setIdx < reps.length) {
                                lastReps = (reps[setIdx] as num).toInt();
                              }
                            }

                            return GymActiveInput(
                              key: ValueKey('${setItem.hashCode}_reps'),
                              value: setItem.reps == 0 ? "" : setItem.reps.toString(),
                              label: 'REPS',
                              placeholder: lastReps != null ? lastReps.toString() : "", // se nunca tiver nada deve começar sem nenhum numero
                              lastValue: lastReps?.toString(),
                              isCompleted: setItem.isCompleted || !canInteract,
                              onChanged: (val) {
                                if (val.trim().isEmpty) {
                                  setItem.reps = 0;
                                } else {
                                  setItem.reps = int.tryParse(val) ?? setItem.reps;
                                }
                              },
                            );
                          })),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Complete Checkbox Button
                    InkWell(
                      onTap: canInteract ? () => _toggleSetCompletion(setIdx) : null,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: setItem.isCompleted
                              ? AppColors.primaryContainer
                              : (canInteract ? AppColors.surfaceContainerHigh : AppColors.surfaceContainerHigh.withValues(alpha: 0.4)),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: setItem.isCompleted
                                ? AppColors.primaryContainer
                                : (canInteract ? AppColors.outlineVariant : AppColors.outlineVariant.withValues(alpha: 0.2)),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          setItem.isCompleted
                              ? Icons.check
                              : (canInteract ? Icons.check : Icons.lock_outline),
                          color: setItem.isCompleted
                              ? AppColors.onPrimaryFixed
                              : (canInteract ? AppColors.onSurfaceVariant : AppColors.onSurfaceVariant.withValues(alpha: 0.3)),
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
                      Icon(Icons.check_circle, color: AppColors.primaryContainer, size: 18),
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
                border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.15)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, color: AppColors.primaryContainer, size: 14),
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
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withValues(alpha: 0.15),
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
                              setState(() => _restBetweenExercisesSeconds -= 15);
                              _saveRestSettings();
                            }
                          },
                          onIncrement: () {
                            if (_restBetweenExercisesSeconds < 300) {
                              setState(() => _restBetweenExercisesSeconds += 15);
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

  Widget _buildHeaderStat(String label, String value, IconData icon, {required Color valueColor}) {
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
                  style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13),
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
                child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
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
                child: const Text('APLICAR', style: TextStyle(fontWeight: FontWeight.bold)),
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
            style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.remove_circle, color: AppColors.primaryContainer, size: 24),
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
          icon: const Icon(Icons.add_circle, color: AppColors.primaryContainer, size: 24),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: value < 300 ? () => onChanged(value + 15) : null,
        ),
      ],
    );
  }

  Widget _buildRestOverlay() {
    final timerMin = _restSecondsRemaining ~/ 60;
    final timerSec = _restSecondsRemaining % 60;
    final timerStr = '${timerMin.toString().padLeft(2, '0')}:${timerSec.toString().padLeft(2, '0')}';
    final double progress = _restTotalSeconds > 0 
        ? (_restSecondsRemaining / _restTotalSeconds).clamp(0.0, 1.0) 
        : 0.0;

    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            // Rest label
            Text(
              _isRestBetweenExercises ? 'DESCANSO ENTRE EXERCÍCIOS' : 'DESCANSO ENTRE SÉRIES',
              style: const TextStyle(
                color: AppColors.primaryContainer,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _exercises[_currentExerciseIndex].exercise.name.toUpperCase(),
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 48),
            // Large circular timer
            SizedBox(
              width: 220,
              height: 220,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 8,
                color: AppColors.primaryContainer,
                backgroundColor: AppColors.surfaceContainerHigh,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              timerStr,
              style: const TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 56,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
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
            const SizedBox(height: 48),
            // Time adjustment
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, color: AppColors.onSurfaceVariant, size: 32),
                  onPressed: () => _adjustRestTimer(-15),
                ),
                const SizedBox(width: 8),
                const Text(
                  'AJUSTAR -15s',
                  style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 16),
                const Text(
                  '+15s',
                  style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, color: AppColors.onSurfaceVariant, size: 32),
                  onPressed: () => _adjustRestTimer(15),
                ),
              ],
            ),
            const SizedBox(height: 32),
            // Skip button
            ElevatedButton(
              onPressed: _skipRestTimer,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryFixed,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
              ),
              child: const Text(
                'PULAR DESCANSO',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.0),
              ),
            ),
            const Spacer(),
          ],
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
          style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 9, fontWeight: FontWeight.bold),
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
            child: const Icon(Icons.remove, size: 12, color: AppColors.primaryContainer),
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
            child: const Icon(Icons.add, size: 12, color: AppColors.primaryContainer),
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
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.0),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryContainer,
            foregroundColor: AppColors.onPrimaryFixed,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: const Text(
          'FINALIZAR TREINO',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.0),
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
          labelText: widget.lastValue != null ? '${widget.label} (últ: ${widget.lastValue})' : widget.label,
          labelStyle: TextStyle(
            color: widget.isCompleted 
                ? AppColors.onSurfaceVariant.withValues(alpha: 0.3) 
                : AppColors.primaryContainer,
            fontSize: 11, // Increased from 9 to 11 for readability
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          hintText: widget.placeholder,
          hintStyle: TextStyle(
            color: AppColors.onSurfaceVariant.withValues(alpha: 0.3),
            fontSize: 16, // Increased from 14 to 16
            fontWeight: FontWeight.bold,
            fontFamily: 'JetBrains Mono',
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: AppColors.primaryContainer, width: 2.0), // Glowing border on focus
            borderRadius: BorderRadius.circular(10),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: AppColors.outlineVariant, width: 1.5),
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
              : AppColors.background, // Cut-out dark background for high contrast
        ),
      ),
    );
  }
}
