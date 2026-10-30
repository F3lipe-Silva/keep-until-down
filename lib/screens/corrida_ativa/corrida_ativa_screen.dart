import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart' hide ActivityType;
import 'package:vibration/vibration.dart';
import '../../theme/app_theme.dart';
import '../../models/workout.dart';
import '../../repositories/workout_repository.dart';
import '../../repositories/shoe_repository.dart';
import '../../models/workout_interval.dart';
import '../../models/activity_modality.dart';
import '../../services/workout_background_service.dart';
import 'widgets/workout_controls.dart';
import 'workout_completed_screen.dart';
import 'widgets/live_map_view.dart';

class CorridaAtivaScreen extends StatefulWidget {
  final List<WorkoutInterval> intervals;
  final String title;
  final String? planTitle;
  final ActivityModality modality;
  final bool askStretching;

  const CorridaAtivaScreen({
    super.key,
    required this.intervals,
    required this.title,
    this.planTitle,
    this.modality = ActivityModality.run,
    this.askStretching = true,
  });

  static int _totalSeconds(List<WorkoutInterval> intervals) {
    return intervals.fold(0, (sum, i) => sum + i.plannedDurationSeconds);
  }

  static Future<List<WorkoutInterval>?> showPreWorkoutDialog(
    BuildContext context,
    String workoutTitle,
    List<WorkoutInterval> intervals,
    ActivityModality modality,
  ) {
    return showDialog<List<WorkoutInterval>>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        StretchingOption selected = StretchingOption.both;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final adjusted = applyStretchingOption(
              intervals,
              selected,
              modality,
            );
            final adjTotalMin = (_totalSeconds(adjusted) / 60).toStringAsFixed(
              0,
            );
            final isTreadmill = adjusted.any((i) => i.hasTreadmillTarget);
            return Dialog(
              backgroundColor: AppColors.surfaceContainerHigh,
              clipBehavior: Clip.antiAlias,
              shape: Theme.of(context).dialogTheme.shape,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            workoutTitle.toUpperCase(),
                            style: const TextStyle(
                              fontFamily: 'Anybody',
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        Icon(
                          modality == ActivityModality.walk
                              ? Icons.directions_walk
                              : modality == ActivityModality.treadmill
                              ? Icons.speed
                              : modality == ActivityModality.stationaryBike
                              ? Icons.directions_bike
                              : modality == ActivityModality.plank
                              ? Icons.fitness_center
                              : modality == ActivityModality.jumpRope
                              ? Icons.bolt
                              : modality == ActivityModality.pushUp
                              ? Icons.accessibility_new
                              : Icons.directions_run,
                          color: AppColors.primaryContainer,
                          size: 28,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.15,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text(
                                'DURAÇÃO',
                                style: TextStyle(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$adjTotalMin min',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  fontFamily: 'JetBrains Mono',
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: 1,
                            height: 24,
                            color: AppColors.outlineVariant.withValues(
                              alpha: 0.3,
                            ),
                          ),
                          Column(
                            children: [
                              const Text(
                                'INTERVALOS',
                                style: TextStyle(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${adjusted.length}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  fontFamily: 'JetBrains Mono',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isTreadmill) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer.withValues(
                            alpha: 0.10,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primaryContainer.withValues(
                              alpha: 0.30,
                            ),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.directions_run,
                              color: AppColors.primaryContainer,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'MODO ESTEIRA • siga a velocidade em km/h e a inclinação mostradas em cada intervalo.',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    const Text(
                      'OPÇÕES DE ALONGAMENTO',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _stretchingChip(
                          context,
                          setDialogState,
                          'Ambos',
                          StretchingOption.both,
                          selected,
                          () => setDialogState(
                            () => selected = StretchingOption.both,
                          ),
                        ),
                        _stretchingChip(
                          context,
                          setDialogState,
                          'Inicial',
                          StretchingOption.onlyInitial,
                          selected,
                          () => setDialogState(
                            () => selected = StretchingOption.onlyInitial,
                          ),
                        ),
                        _stretchingChip(
                          context,
                          setDialogState,
                          'Final',
                          StretchingOption.onlyFinal,
                          selected,
                          () => setDialogState(
                            () => selected = StretchingOption.onlyFinal,
                          ),
                        ),
                        _stretchingChip(
                          context,
                          setDialogState,
                          'Nenhum',
                          StretchingOption.none,
                          selected,
                          () => setDialogState(
                            () => selected = StretchingOption.none,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'ROTEIRO DE INTERVALOS',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            for (int i = 0; i < adjusted.length; i++)
                              _timelineItem(
                                i,
                                adjusted.length,
                                adjusted[i],
                                modality,
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: AppColors.outlineVariant,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'CANCELAR',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.pop(ctx, adjusted),
                            icon: const Icon(Icons.play_arrow, size: 20),
                            label: const Text(
                              'INICIAR',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryContainer,
                              foregroundColor: AppColors.onPrimaryFixed,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  static Widget _stretchingChip(
    BuildContext context,
    StateSetter setState,
    String label,
    StretchingOption option,
    StretchingOption selected,
    VoidCallback onTap,
  ) {
    final isSelected = option == selected;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
      labelStyle: TextStyle(
        color: isSelected
            ? AppColors.onPrimaryFixed
            : AppColors.onSurfaceVariant,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  static Widget _timelineItem(
    int index,
    int total,
    WorkoutInterval interval,
    ActivityModality modality,
  ) {
    final isFirst = index == 0;
    final isLast = index == total - 1;
    final isPlank = modality == ActivityModality.plank;
    final isJumpRope = modality == ActivityModality.jumpRope;
    final isPushUp = modality == ActivityModality.pushUp;

    final isWarmup =
        isFirst &&
        interval.type == ActivityType.walk &&
        (isPlank
            ? interval.durationSeconds == 60
            : ((isJumpRope || isPushUp)
                  ? interval.durationSeconds == 120
                  : interval.durationSeconds == 300));
    final isCooldown =
        isLast &&
        interval.type == ActivityType.walk &&
        (isPlank
            ? interval.durationSeconds == 60
            : ((isJumpRope || isPushUp)
                  ? interval.durationSeconds == 120
                  : interval.durationSeconds == 300));
    final isRun = interval.type == ActivityType.run;

    final String label;
    final Color dotColor;
    if (isWarmup) {
      label = isPlank ? 'Alongamento Inicial' : 'Aquecimento';
      dotColor = Colors.blueAccent;
    } else if (isCooldown) {
      label = isPlank ? 'Alongamento Final' : 'Desaquecimento';
      dotColor = Colors.blueAccent;
    } else {
      if (isPlank) {
        label = isRun ? 'Prancha' : 'Descanso';
        dotColor = isRun
            ? AppColors.primaryContainer
            : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else if (modality == ActivityModality.stationaryBike) {
        label = isRun ? 'Pedalada Forte' : 'Pedalada Leve';
        dotColor = isRun
            ? AppColors.primaryContainer
            : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else if (modality == ActivityModality.walk) {
        label = isRun ? 'Caminhada Rápida' : 'Caminhada';
        dotColor = isRun
            ? AppColors.primaryContainer
            : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else if (isJumpRope) {
        label = isRun ? 'Salto de Corda' : 'Descanso';
        dotColor = isRun
            ? AppColors.primaryContainer
            : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else if (isPushUp) {
        label = isRun ? 'Flexões' : 'Descanso';
        dotColor = isRun
            ? AppColors.primaryContainer
            : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else {
        label = isRun ? 'Corrida' : 'Caminhada / Trote';
        dotColor = isRun
            ? const Color(0xFFFC5200)
            : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      }
    }

    final String valStr = interval.repetitions != null
        ? '${interval.repetitions} reps'
        : (interval.durationSeconds != null
              ? '${(interval.durationSeconds! ~/ 60)}:${(interval.durationSeconds! % 60).toString().padLeft(2, '0')} min'
              : '${interval.distanceKm!.toStringAsFixed(2)} km');
    final targetParts = <String>[];
    if (interval.targetSpeedKph != null) {
      targetParts.add('${interval.targetSpeedKph!.toStringAsFixed(1)} km/h');
    }
    if (interval.targetInclinePercent != null) {
      targetParts.add(
        '${interval.targetInclinePercent!.toStringAsFixed(1)}% incl.',
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: dotColor.withValues(alpha: 0.4),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 24,
                color: AppColors.outlineVariant.withValues(alpha: 0.3),
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    softWrap: true,
                    style: TextStyle(
                      color: isRun || isWarmup || isCooldown
                          ? AppColors.primary
                          : AppColors.onSurfaceVariant,
                      fontWeight: isRun || isWarmup || isCooldown
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        valStr,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontFamily: 'JetBrains Mono',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      if (targetParts.isNotEmpty)
                        Text(
                          targetParts.join(' • '),
                          textAlign: TextAlign.right,
                          softWrap: true,
                          style: const TextStyle(
                            color: AppColors.primaryContainer,
                            fontFamily: 'JetBrains Mono',
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  State<CorridaAtivaScreen> createState() => _CorridaAtivaScreenState();
}

enum StretchingOption { both, onlyInitial, onlyFinal, none }

List<WorkoutInterval> applyStretchingOption(
  List<WorkoutInterval> intervals,
  StretchingOption option,
  ActivityModality modality,
) {
  List<WorkoutInterval> list = List.from(intervals);
  final bool hasInitial = _hasInitialStretchingStatic(list);
  final bool hasFinal = _hasFinalStretchingStatic(list);

  if (hasInitial &&
      (option == StretchingOption.onlyFinal ||
          option == StretchingOption.none)) {
    list.removeAt(0);
  }
  if (hasFinal &&
      (option == StretchingOption.onlyInitial ||
          option == StretchingOption.none)) {
    list.removeLast();
  }

  final stretchDuration = modality == ActivityModality.plank
      ? 60
      : (modality == ActivityModality.jumpRope ||
                modality == ActivityModality.pushUp
            ? 120
            : 300);
  final bool nowHasInitial = _hasInitialStretchingStatic(list);
  final bool nowHasFinal = _hasFinalStretchingStatic(list);

  if (!nowHasInitial &&
      (option == StretchingOption.both ||
          option == StretchingOption.onlyInitial)) {
    list.insert(
      0,
      WorkoutInterval(
        type: ActivityType.walk,
        durationSeconds: stretchDuration,
      ),
    );
  }
  if (!nowHasFinal &&
      (option == StretchingOption.both ||
          option == StretchingOption.onlyFinal)) {
    list.add(
      WorkoutInterval(
        type: ActivityType.walk,
        durationSeconds: stretchDuration,
      ),
    );
  }

  return list;
}

bool _hasInitialStretchingStatic(List<WorkoutInterval> intervals) {
  if (intervals.isEmpty) return false;
  final first = intervals.first;
  return first.type == ActivityType.walk &&
      (first.durationSeconds == 300 ||
          first.durationSeconds == 60 ||
          first.durationSeconds == 120);
}

bool _hasFinalStretchingStatic(List<WorkoutInterval> intervals) {
  if (intervals.length < 2) return false;
  final last = intervals.last;
  return last.type == ActivityType.walk &&
      (last.durationSeconds == 300 ||
          last.durationSeconds == 60 ||
          last.durationSeconds == 120);
}

class _CorridaAtivaScreenState extends State<CorridaAtivaScreen> {
  final FlutterTts _tts = FlutterTts();
  late List<WorkoutInterval> _activeIntervals;
  int _currentIntervalIndex = 0;
  int _elapsedIntervalTime = 0;
  int _totalTime = 0;
  late int _totalPlannedTime;
  double _distance = 0.0;
  double _intervalDistance = 0.0;
  double _pace = 0.0; // min/km
  Position? _lastPosition;
  final List<Map<String, double>> _path = [];
  final List<double> _splits = [];
  int _lastSplitTotalSeconds = 0;
  bool _isPaused = false;
  bool _showMap = false;
  bool _halfwayAnnounced = false;
  Timer? _timer;
  final Stopwatch _workoutClock = Stopwatch();
  StreamSubscription<Position>? _positionStream;

  // Screen lock
  bool _isLocked = false;
  Timer? _lockTimer;
  int _lockHoldMs = 0;

  // Countdown
  int _lastCountdownSpoken = 0;

  // Notification update throttle
  int _notifUpdateCounter = 0;

  bool get _isTreadmillWorkout =>
      widget.modality == ActivityModality.treadmill ||
      _activeIntervals.any((interval) => interval.hasTreadmillTarget);

  @override
  void initState() {
    super.initState();
    WorkoutBackgroundService.start();
    _initTts();
    _activeIntervals = List.from(widget.intervals);
    _totalPlannedTime = _activeIntervals.fold(
      0,
      (sum, i) => sum + i.plannedDurationSeconds,
    );

    if (widget.askStretching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showStretchingSelectionDialog();
      });
    } else {
      if (_isTreadmillWorkout ||
          widget.modality == ActivityModality.stationaryBike ||
          widget.modality == ActivityModality.plank ||
          widget.modality == ActivityModality.jumpRope ||
          widget.modality == ActivityModality.pushUp) {
        _startIndoorTracking();
      } else {
        _checkLocationPermission();
      }
    }
  }

  void _showStretchingSelectionDialog() {
    CorridaAtivaScreen.showPreWorkoutDialog(
      context,
      widget.title.isNotEmpty ? widget.title : 'Alongamento / Aquecimento',
      widget.intervals,
      widget.modality,
    ).then((intervals) {
      if (intervals == null) return;
      setState(() {
        _activeIntervals = intervals;
        _totalPlannedTime = _activeIntervals.fold(
          0,
          (sum, i) => sum + i.plannedDurationSeconds,
        );
      });
      if (_isTreadmillWorkout ||
          widget.modality == ActivityModality.stationaryBike ||
          widget.modality == ActivityModality.plank ||
          widget.modality == ActivityModality.jumpRope ||
          widget.modality == ActivityModality.pushUp) {
        _startIndoorTracking();
      } else {
        _checkLocationPermission();
      }
    });
  }

  void _startIndoorTracking() {
    _speakInterval(_activeIntervals[0]);
    _startTimer();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage("pt-BR");
    await _tts.setSpeechRate(0.5);
  }

  Future<void> _speakInterval(WorkoutInterval interval) async {
    String message = "";
    final isBike = widget.modality == ActivityModality.stationaryBike;
    final isWalk = widget.modality == ActivityModality.walk;
    final isPlank = widget.modality == ActivityModality.plank;
    final isJumpRope = widget.modality == ActivityModality.jumpRope;
    final isPushUp = widget.modality == ActivityModality.pushUp;

    if (_activeIntervals.length == 1) {
      if (isBike) {
        message = "Começar pedalada";
      } else if (isWalk) {
        message = "Começar caminhada";
      } else if (isPlank) {
        message = "Começar prancha";
      } else if (isJumpRope) {
        message = "Começar salto";
      } else if (isPushUp) {
        message = "Começar flexões";
      } else {
        message = "Começar corrida";
      }
    } else {
      if (interval.type == ActivityType.run) {
        if (isPlank) {
          message = "Começar prancha";
        } else if (isJumpRope) {
          message = "Começar salto";
        } else if (isPushUp) {
          message = "Começar flexões";
        } else {
          message = isBike ? "Começar pedalada" : "Começar corrida";
        }
      } else if (interval.type == ActivityType.walk) {
        if (_currentIntervalIndex == 0) {
          message = "Iniciar aquecimento";
        } else if (_currentIntervalIndex == _activeIntervals.length - 1) {
          message = "Iniciar desaquecimento";
        } else {
          if (isPlank || isJumpRope || isPushUp) {
            message = "Começar descanso";
          } else {
            message = isBike ? "Recuperar pedalada" : "Começar caminhada";
          }
        }
      }
    }

    if (_isTreadmillWorkout && interval.targetSpeedKph != null) {
      final speed = interval.targetSpeedKph!
          .toStringAsFixed(1)
          .replaceAll('.', ',');
      final incline = interval.targetInclinePercent;
      message += '. Ajuste a esteira para $speed quilômetros por hora';
      if (incline != null) {
        final inclineText = incline.toStringAsFixed(1).replaceAll('.', ',');
        message += ' e inclinação de $inclineText por cento';
      }
      if (interval.cue != null && interval.cue!.trim().isNotEmpty) {
        message += '. ${interval.cue}';
      }
    }

    if (message.isNotEmpty) {
      await _tts.speak(message);
    }
  }

  Future<void> _announceSplit(int km, double splitSeconds) async {
    final minutes = splitSeconds ~/ 60;
    final seconds = (splitSeconds % 60).round();
    String paceSpeech = "$minutes minuto${minutes != 1 ? 's' : ''}";
    if (seconds > 0) {
      paceSpeech += " e $seconds segundo${seconds != 1 ? 's' : ''}";
    }

    final totalMinutes = _totalTime ~/ 60;
    final totalRemainingSeconds = _totalTime % 60;
    String totalTimeSpeech =
        "$totalMinutes minuto${totalMinutes != 1 ? 's' : ''}";
    if (totalRemainingSeconds > 0) {
      totalTimeSpeech +=
          " e $totalRemainingSeconds segundo${totalRemainingSeconds != 1 ? 's' : ''}";
    }

    final message =
        "Quilômetro $km concluído. Ritmo de $paceSpeech por quilômetro. Tempo total de $totalTimeSpeech.";
    await _tts.speak(message);
  }

  Future<void> _checkLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      _startTracking();
    } else {
      if (!mounted) return;
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.location_off, color: Colors.orangeAccent),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'GPS não disponível',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontFamily: 'Anybody',
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'O GPS não está ativo ou a permissão foi negada.\n\n'
            'Você pode continuar sem GPS, mas o percurso NÃO será gravado e a distância não será calculada.',
            style: TextStyle(color: AppColors.onSurfaceVariant, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(
                'CANCELAR TREINO',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryFixed,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'CONTINUAR MESMO ASSIM',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
      if (proceed == true && mounted) {
        _speakInterval(_activeIntervals[0]);
        _startTimer();
      } else if (mounted) {
        WorkoutBackgroundService.stop();
        Navigator.of(context).pop();
      }
    }
  }

  void _startTracking() {
    _speakInterval(_activeIntervals[0]);
    _startTimer();
    _positionStream =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
          ),
        ).listen((Position position) {
          if (!mounted || position.accuracy > 35) return;
          if (!_isPaused) {
            if (_lastPosition != null) {
              final distanceInMeters = Geolocator.distanceBetween(
                _lastPosition!.latitude,
                _lastPosition!.longitude,
                position.latitude,
                position.longitude,
              );
              final seconds =
                  position.timestamp
                      .difference(_lastPosition!.timestamp)
                      .inMilliseconds /
                  1000;
              if (seconds > 0 && distanceInMeters / seconds > 25) {
                _lastPosition = position;
                return;
              }
              setState(() {
                _distance += distanceInMeters / 1000.0;
                _intervalDistance += distanceInMeters / 1000.0;
                // Pace = (tempo em minutos) / (distancia em km)
                if (_distance > 0) {
                  _pace = (_totalTime / 60.0) / _distance;
                }

                final int currentKm = _distance.floor();
                while (currentKm > _splits.length) {
                  final int splitNum = _splits.length + 1;
                  final double splitTime = (_totalTime - _lastSplitTotalSeconds)
                      .toDouble();
                  _splits.add(splitTime);
                  _lastSplitTotalSeconds = _totalTime;

                  _announceSplit(splitNum, splitTime);
                  Vibration.vibrate(pattern: [0, 200, 100, 200]);
                }
              });
            }
            _path.add({'lat': position.latitude, 'lng': position.longitude});
            _lastPosition = position;
          }
        });
  }

  void _startTimer() {
    _timer?.cancel();
    _workoutClock.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isPaused) return;
      final missedSeconds = _workoutClock.elapsed.inSeconds - _totalTime;
      if (missedSeconds <= 0) return;
      setState(() {
        for (var tick = 0; tick < missedSeconds && timer.isActive; tick++) {
          _totalTime++;
          _elapsedIntervalTime++;

          final currentInterval = _activeIntervals[_currentIntervalIndex];
          if (_isTreadmillWorkout && currentInterval.targetSpeedKph != null) {
            final speed = currentInterval.targetSpeedKph!;
            final distanceDelta = speed / 3600;
            _distance += distanceDelta;
            _intervalDistance += distanceDelta;
            _pace = speed > 0 ? 60 / speed : 0;

            final currentKm = _distance.floor();
            while (currentKm > _splits.length) {
              final splitNum = _splits.length + 1;
              final splitTime = (_totalTime - _lastSplitTotalSeconds)
                  .toDouble();
              _splits.add(splitTime);
              _lastSplitTotalSeconds = _totalTime;
              _announceSplit(splitNum, splitTime);
              Vibration.vibrate(pattern: [0, 200, 100, 200]);
            }
          } else if (_distance > 0) {
            _pace = (_totalTime / 60.0) / _distance;
          }

          bool intervalFinished = false;

          // Check for halfway of total workout time
          if (!_halfwayAnnounced &&
              _totalPlannedTime > 0 &&
              _totalTime >= (_totalPlannedTime / 2)) {
            _halfwayAnnounced = true;
            _tts.speak(
              _isTreadmillWorkout
                  ? 'Metade do treino concluída. Mantenha o ritmo planejado.'
                  : 'Metade do treino concluída, hora de começar a voltar',
            );
          }

          // Notify once per tick callback, including when the app was asleep.
          _notifUpdateCounter++;

          // 3-second beep countdown before interval ends
          if (currentInterval.durationSeconds != null &&
              currentInterval.repetitions == null) {
            final remaining =
                currentInterval.durationSeconds! - _elapsedIntervalTime;
            if (remaining > 0 &&
                remaining <= 3 &&
                remaining != _lastCountdownSpoken) {
              _lastCountdownSpoken = remaining;
              HapticFeedback.lightImpact();
              Vibration.vibrate(duration: 100);
            }
          }

          if (currentInterval.repetitions != null) {
            // Reps-based intervals are manually completed by the user
            intervalFinished = false;
          } else if (currentInterval.durationSeconds != null) {
            intervalFinished =
                _elapsedIntervalTime >= currentInterval.durationSeconds!;
          } else if (currentInterval.distanceKm != null) {
            intervalFinished = _intervalDistance >= currentInterval.distanceKm!;
          }

          if (intervalFinished) {
            if (_currentIntervalIndex < _activeIntervals.length - 1) {
              _currentIntervalIndex++;
              _elapsedIntervalTime = 0;
              _intervalDistance = 0.0;
              _lastCountdownSpoken = 0;

              _speakInterval(_activeIntervals[_currentIntervalIndex]);
              Vibration.vibrate(duration: 500); // Trigger robust vibration
            } else {
              _completeWorkout();
            }
          }
        }
        if (_notifUpdateCounter >= 5) {
          _notifUpdateCounter %= 5;
          WorkoutBackgroundService.updateNotification(
            time: _formatDuration(_totalTime),
            totalTime: _formatDuration(_totalPlannedTime),
          );
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _workoutClock.stop();
    _positionStream?.cancel();
    _lockTimer?.cancel();
    WorkoutBackgroundService.stop();
    _tts.stop();
    super.dispose();
  }

  void _togglePause() => setState(() {
    _isPaused = !_isPaused;
    if (_isPaused) {
      _workoutClock.stop();
    } else {
      _workoutClock.start();
    }
    // Avoid counting the distance traveled while the recording was paused.
    _lastPosition = null;
  });

  void _completeRepSet() {
    setState(() {
      if (_currentIntervalIndex < _activeIntervals.length - 1) {
        _currentIntervalIndex++;
        _elapsedIntervalTime = 0;
        _intervalDistance = 0.0;
        _lastCountdownSpoken = 0;
        _speakInterval(_activeIntervals[_currentIntervalIndex]);
        Vibration.vibrate(duration: 500);
      } else {
        _completeWorkout();
      }
    });
  }

  void _skipNext() {
    setState(() {
      if (_currentIntervalIndex < _activeIntervals.length - 1) {
        _currentIntervalIndex++;
        _elapsedIntervalTime = 0;
        _intervalDistance = 0.0;
        _lastCountdownSpoken = 0;

        _speakInterval(_activeIntervals[_currentIntervalIndex]);
        Vibration.vibrate(duration: 500); // Trigger vibration on manual skip
      }
    });
  }

  void _skipPrevious() {
    setState(() {
      if (_currentIntervalIndex > 0) {
        _currentIntervalIndex--;
        _elapsedIntervalTime = 0;
      }
    });
  }

  void _skipInterval() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Pular Intervalo?',
          style: TextStyle(color: AppColors.primary),
        ),
        content: const Text(
          'Tem certeza que deseja pular este intervalo?',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                if (_currentIntervalIndex < _activeIntervals.length - 1) {
                  _currentIntervalIndex++;
                  _elapsedIntervalTime = 0;
                  _intervalDistance = 0.0; // Reset interval distance
                } else {
                  _completeWorkout();
                }
              });
            },
            child: const Text(
              'PULAR',
              style: TextStyle(color: AppColors.primaryContainer),
            ),
          ),
        ],
      ),
    );
  }

  void _finishWorkout() {
    final bool isPartial = _currentIntervalIndex < _activeIntervals.length - 1;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Finalizar Treino',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
        ),
        content: const Text(
          'Deseja salvar sua atividade ou descartar os dados do treino?',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _confirmDiscardWorkout();
            },
            child: const Text(
              'DESCARTAR',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              if (isPartial) {
                _showPartialSaveWarning();
              } else {
                _completeWorkout(isPartial: false);
              }
            },
            child: const Text(
              'SALVAR',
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

  void _showPartialSaveWarning() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Treino Incompleto',
                style: TextStyle(
                  color: AppColors.primary,
                  fontFamily: 'Anybody',
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Você ainda não concluiu todos os intervalos deste treino.\n\n'
          'Se salvar agora, este treino NÃO será contado como concluído para progressão do plano de treino, '
          'e você precisará refazê-lo para liberar o próximo dia.',
          style: TextStyle(color: AppColors.onSurfaceVariant, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'VOLTAR AO TREINO',
              style: TextStyle(
                color: AppColors.primaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _completeWorkout(isPartial: true);
            },
            child: const Text(
              'SALVAR MESMO ASSIM',
              style: TextStyle(
                color: Colors.orangeAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDiscardWorkout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Descartar Treino?',
          style: TextStyle(color: Colors.redAccent, fontFamily: 'Anybody'),
        ),
        content: const Text(
          'Tem certeza que deseja descartar este treino? Todos os dados serão perdidos permanentemente.',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text(
              'DESCARTAR',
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

  void _completeWorkout({bool isPartial = false}) async {
    _timer?.cancel();
    _workoutClock.stop();
    _positionStream?.cancel();

    double finalDistance = _distance;
    final isTreadmill = _isTreadmillWorkout;
    final isBike = widget.modality == ActivityModality.stationaryBike;
    final isPlank = widget.modality == ActivityModality.plank;
    final isJumpRope = widget.modality == ActivityModality.jumpRope;
    final isPushUp = widget.modality == ActivityModality.pushUp;

    if (isBike && mounted) {
      final data = await _showIndoorSummaryDialog();
      if (data != null) {
        finalDistance = data['distance'] ?? 0.0;
      }
    }

    if (isTreadmill && mounted) {
      final data = await _showTreadmillSummaryDialog(_distance);
      if (data != null) {
        finalDistance = data['distance'] ?? _distance;
      }
    }

    // Check if it's a plan workout (has multiple intervals and is not just a single run interval)
    final isPlanWorkout = _activeIntervals.length > 1;

    final finalSplits = List<double>.from(_splits);
    if (!isBike && !isPlank && !isJumpRope && !isPushUp) {
      final double remainingDist = _distance - finalSplits.length;
      if (remainingDist > 0.01) {
        final double remainingTime = (_totalTime - _lastSplitTotalSeconds)
            .toDouble();
        final double partialPace = remainingTime / remainingDist;
        finalSplits.add(partialPace);
      }
    }

    final workoutTitle = isPartial ? '${widget.title} (Parcial)' : widget.title;

    final workout = Workout(
      title: workoutTitle,
      date: DateTime.now(),
      totalSeconds: _totalTime,
      intervalsCompleted: isPlanWorkout ? _currentIntervalIndex + 1 : null,
      totalIntervals: isPlanWorkout ? _activeIntervals.length : null,
      distance: finalDistance,
      path: _path,
      splits: finalSplits,
      modality: widget.modality,
      planTitle: widget.planTitle,
    );

    await WorkoutRepository().addWorkout(workout);

    if (widget.modality == ActivityModality.run ||
        widget.modality == ActivityModality.walk) {
      await ShoeRepository().loadShoes();
      await ShoeRepository().addMileageToActiveShoe(finalDistance);
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => WorkoutCompletedScreen(workout: workout),
        ),
      );
    }
  }

  Future<Map<String, double>?> _showIndoorSummaryDialog() async {
    final distController = TextEditingController();
    return showDialog<Map<String, double>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Dados da Ergométrica',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Insira a distância total percorrida indicada no painel da bicicleta:',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: distController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(
                color: AppColors.primary,
                fontFamily: 'JetBrains Mono',
              ),
              decoration: const InputDecoration(
                labelText: 'Distância',
                suffixText: 'km',
                labelStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.primaryContainer),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop({'distance': 0.0});
            },
            child: const Text(
              'PULAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () {
              final double d =
                  double.tryParse(distController.text.replaceAll(',', '.')) ??
                  0.0;
              Navigator.of(context).pop({'distance': d});
            },
            child: const Text(
              'SALVAR',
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

  Future<Map<String, double>?> _showTreadmillSummaryDialog(
    double estimatedDistance,
  ) async {
    final distController = TextEditingController(
      text: estimatedDistance.toStringAsFixed(2),
    );
    return showDialog<Map<String, double>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Distância da Esteira',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              estimatedDistance > 0
                  ? 'O app estimou ${estimatedDistance.toStringAsFixed(2)} km a partir das velocidades planejadas. Se o painel da esteira mostrar outro valor, informe abaixo para salvar a distância real.'
                  : 'Informe a distância indicada no painel da esteira. Sem GPS ou velocidade configurada, o aplicativo não estima a distância.',
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: distController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(
                color: AppColors.primary,
                fontFamily: 'JetBrains Mono',
              ),
              decoration: const InputDecoration(
                labelText: 'Distância no painel',
                suffixText: 'km',
                labelStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.primaryContainer),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop({'distance': estimatedDistance}),
            child: Text(
              estimatedDistance > 0 ? 'USAR ESTIMADA' : 'PULAR',
              style: const TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () {
              final parsed = double.tryParse(
                distController.text.replaceAll(',', '.'),
              );
              Navigator.of(context).pop({
                'distance': parsed != null && parsed >= 0
                    ? parsed
                    : estimatedDistance,
              });
            },
            child: const Text(
              'SALVAR',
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

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  String _formatPace(double pace) {
    if (pace.isInfinite || pace.isNaN || pace < 0.1) return '--:--';
    final minutes = pace.floor();
    final seconds = ((pace - minutes) * 60).round();
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  void _startLockHold() {
    _lockHoldMs = 0;
    _lockTimer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      _lockHoldMs += 50;
      if (_lockHoldMs >= 3000) {
        t.cancel();
        _lockTimer = null;
        setState(() {
          _isLocked = !_isLocked;
          _lockHoldMs = 0;
        });
      } else {
        setState(() {});
      }
    });
  }

  void _cancelLockHold() {
    _lockTimer?.cancel();
    _lockTimer = null;
    setState(() {
      _lockHoldMs = 0;
    });
  }

  double get _lockProgress => (_lockHoldMs / 3000).clamp(0.0, 1.0);

  Widget _buildLockButton() {
    final progress = _lockProgress;
    final isHolding = _lockTimer != null;
    return Positioned(
      top: 50,
      right: 20,
      child: GestureDetector(
        onLongPressStart: (_) => _startLockHold(),
        onLongPressEnd: (_) => _cancelLockHold(),
        onLongPressCancel: _cancelLockHold,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHigh.withValues(alpha: 0.9),
            shape: BoxShape.circle,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isHolding)
                SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 3,
                    color: _isLocked
                        ? Colors.orangeAccent
                        : AppColors.primaryContainer,
                    backgroundColor: AppColors.outlineVariant.withValues(
                      alpha: 0.3,
                    ),
                  ),
                ),
              Icon(
                _isLocked ? Icons.lock : Icons.lock_open,
                color: _isLocked
                    ? Colors.orangeAccent
                    : AppColors.primaryContainer,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatIntervalLabel(
    WorkoutInterval interval,
    ActivityModality modality,
  ) {
    final isRun = interval.type == ActivityType.run;
    if (modality == ActivityModality.plank) {
      return isRun ? 'Prancha' : 'Descanso';
    } else if (modality == ActivityModality.stationaryBike) {
      return isRun ? 'Pedalada Forte' : 'Pedalada Leve';
    } else if (modality == ActivityModality.walk) {
      return isRun ? 'Caminhada Rápida' : 'Caminhada';
    } else if (modality == ActivityModality.jumpRope) {
      return isRun ? 'Salto de Corda' : 'Descanso';
    } else if (modality == ActivityModality.pushUp) {
      return isRun ? 'Flexões' : 'Descanso';
    } else {
      return isRun ? 'Corrida' : 'Caminhada / Trote';
    }
  }

  String _formatIntervalValue(WorkoutInterval interval) {
    if (interval.repetitions != null) {
      return '${interval.repetitions} reps';
    }
    if (interval.durationSeconds != null) {
      return '${(interval.durationSeconds! ~/ 60)}:${(interval.durationSeconds! % 60).toString().padLeft(2, '0')} min';
    }
    if (interval.distanceKm != null) {
      return '${interval.distanceKm!.toStringAsFixed(2)} km';
    }
    return '';
  }

  String _formatTreadmillTarget(WorkoutInterval interval) {
    final parts = <String>[];
    if (interval.targetSpeedKph != null) {
      parts.add('${interval.targetSpeedKph!.toStringAsFixed(1)} km/h');
    }
    if (interval.targetInclinePercent != null) {
      parts.add('${interval.targetInclinePercent!.toStringAsFixed(1)}% incl.');
    }
    return parts.join(' • ');
  }

  Widget _buildNextUpPreview(ActivityModality modality) {
    if (_currentIntervalIndex + 1 >= _activeIntervals.length) {
      return const SizedBox.shrink();
    }
    final next = _activeIntervals[_currentIntervalIndex + 1];
    final label = _formatIntervalLabel(next, modality);
    final value = _formatIntervalValue(next);
    final target = _formatTreadmillTarget(next);
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.timer_outlined,
            size: 18,
            color: AppColors.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Próximo: $label • $value${target.isEmpty ? '' : ' • $target'}',
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontFamily: 'Anybody',
              ),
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

  @override
  Widget build(BuildContext context) {
    final currentInterval = _activeIntervals[_currentIntervalIndex];
    final isTreadmill = _isTreadmillWorkout;
    final isBike = widget.modality == ActivityModality.stationaryBike;
    final isPlank = widget.modality == ActivityModality.plank;
    final isJumpRope = widget.modality == ActivityModality.jumpRope;
    final isPushUp = widget.modality == ActivityModality.pushUp;
    final isRunning = currentInterval.type == ActivityType.run;
    final String workoutTypeText;
    if (_activeIntervals.length == 1) {
      if (isBike) {
        workoutTypeText = 'PEDALADA';
      } else if (widget.modality == ActivityModality.walk) {
        workoutTypeText = 'CAMINHADA';
      } else if (isPlank) {
        workoutTypeText = 'PRANCHA';
      } else if (isJumpRope) {
        workoutTypeText = 'PULAR CORDA';
      } else if (isPushUp) {
        workoutTypeText = 'FLEXÃO';
      } else {
        workoutTypeText = 'CORRIDA';
      }
    } else {
      if (isBike) {
        workoutTypeText = isRunning
            ? 'PEDALADA FORTE'
            : (_currentIntervalIndex == 0
                  ? 'AQUECIMENTO'
                  : (_currentIntervalIndex == _activeIntervals.length - 1
                        ? 'DESAQUECIMENTO'
                        : 'PEDALADA LEVE'));
      } else if (isPlank) {
        workoutTypeText = isRunning
            ? 'PRANCHA'
            : (_currentIntervalIndex == 0
                  ? 'ALONGAMENTO INICIAL'
                  : (_currentIntervalIndex == _activeIntervals.length - 1
                        ? 'ALONGAMENTO FINAL'
                        : 'DESCANSO'));
      } else if (isJumpRope) {
        workoutTypeText = isRunning
            ? 'SALTO DE CORDA'
            : (_currentIntervalIndex == 0
                  ? 'AQUECIMENTO'
                  : (_currentIntervalIndex == _activeIntervals.length - 1
                        ? 'DESAQUECIMENTO'
                        : 'DESCANSO'));
      } else if (isPushUp) {
        workoutTypeText = isRunning
            ? 'FLEXÕES'
            : (_currentIntervalIndex == 0
                  ? 'AQUECIMENTO'
                  : (_currentIntervalIndex == _activeIntervals.length - 1
                        ? 'DESAQUECIMENTO'
                        : 'DESCANSO'));
      } else {
        workoutTypeText = isRunning
            ? 'CORRIDA'
            : (_currentIntervalIndex == 0
                  ? 'AQUECIMENTO'
                  : (_currentIntervalIndex == _activeIntervals.length - 1
                        ? 'DESAQUECIMENTO'
                        : 'CAMINHADA'));
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_isLocked) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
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
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text(
                  'CANCELAR',
                  style: TextStyle(color: AppColors.onSurfaceVariant),
                ),
              ),
              TextButton(
                onPressed: () {
                  _timer?.cancel();
                  _positionStream?.cancel();
                  WorkoutBackgroundService.stop();
                  Navigator.pop(ctx, true);
                },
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
        if (leave == true && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            if (!isTreadmill &&
                !isBike &&
                !isPlank &&
                !isJumpRope &&
                !isPushUp &&
                _showMap)
              LiveMapView(path: _path),
            if (!isTreadmill &&
                !isBike &&
                !isPlank &&
                !isJumpRope &&
                !isPushUp &&
                _showMap)
              Container(
                color: AppColors.background.withValues(alpha: 0.6),
              ), // Overlay
            AbsorbPointer(
              absorbing: _isLocked,
              child: Column(
                children: [
                  const SizedBox(height: 50),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'INTERVAL ${_currentIntervalIndex + 1} / ${_activeIntervals.length}',
                              style: const TextStyle(
                                color: AppColors.primaryContainer,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'JetBrains Mono',
                              ),
                            ),
                            if (!isTreadmill &&
                                !isBike &&
                                !isPlank &&
                                !isJumpRope &&
                                !isPushUp)
                              IconButton(
                                icon: Icon(
                                  _showMap ? Icons.map : Icons.map_outlined,
                                  color: AppColors.primary,
                                ),
                                onPressed: () =>
                                    setState(() => _showMap = !_showMap),
                              )
                            else if (isTreadmill)
                              const Icon(
                                Icons.speed,
                                color: AppColors.primaryContainer,
                              )
                            else
                              Icon(
                                isPlank
                                    ? Icons.fitness_center
                                    : (isJumpRope
                                          ? Icons.bolt
                                          : (isPushUp
                                                ? Icons.accessibility_new
                                                : Icons.directions_bike)),
                                color: AppColors.primaryContainer,
                              ),
                            Text(
                              '${_formatDuration(_totalTime)} / ${_formatDuration(_totalPlannedTime)}',
                              style: const TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 14,
                                fontFamily: 'JetBrains Mono',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            if (isBike || isPlank) ...[
                              Text(
                                '${(_totalTime * (isBike ? 0.15 : 0.08)).toStringAsFixed(0)} kcal',
                                style: const TextStyle(
                                  color: AppColors.onSurface,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                isPlank ? 'Prancha Core' : 'Indoor Estático',
                                style: const TextStyle(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 16,
                                  fontFamily: 'Anybody',
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ] else if (isPushUp || isJumpRope) ...[
                              Text(
                                _formatDuration(_totalTime),
                                style: const TextStyle(
                                  color: AppColors.onSurface,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                isPushUp ? 'Flexão' : 'Corda',
                                style: const TextStyle(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 16,
                                  fontFamily: 'Anybody',
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ] else if (isTreadmill) ...[
                              Text(
                                '${_distance.toStringAsFixed(2)} km est.',
                                style: const TextStyle(
                                  color: AppColors.onSurface,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                currentInterval.targetSpeedKph != null
                                    ? '${currentInterval.targetSpeedKph!.toStringAsFixed(1)} km/h'
                                    : '-- km/h',
                                style: const TextStyle(
                                  color: AppColors.primaryContainer,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ] else ...[
                              Text(
                                '${_distance.toStringAsFixed(2)} km',
                                style: const TextStyle(
                                  color: AppColors.onSurface,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${_formatPace(_pace)} min/km',
                                style: const TextStyle(
                                  color: AppColors.onSurface,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (currentInterval.repetitions == null)
                    LinearProgressIndicator(
                      value: currentInterval.durationSeconds != null
                          ? _elapsedIntervalTime /
                                currentInterval.durationSeconds!
                          : _intervalDistance /
                                (currentInterval.distanceKm ?? 1.0),
                      color: isRunning
                          ? AppColors.primaryContainer
                          : AppColors.outlineVariant,
                    ),
                  // Only show Skip button if it's a warm-up or cool-down interval
                  if (_activeIntervals.length > 1 &&
                      ((_currentIntervalIndex == 0 &&
                              currentInterval.type == ActivityType.walk &&
                              (isPlank || isPushUp || isJumpRope
                                  ? currentInterval.durationSeconds == 60 ||
                                        currentInterval.durationSeconds == 120
                                  : currentInterval.durationSeconds == 300)) ||
                          (_currentIntervalIndex ==
                                  _activeIntervals.length - 1 &&
                              currentInterval.type == ActivityType.walk &&
                              (isPlank || isPushUp || isJumpRope
                                  ? currentInterval.durationSeconds == 60 ||
                                        currentInterval.durationSeconds == 120
                                  : currentInterval.durationSeconds == 300))))
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: TextButton(
                        onPressed: _skipInterval,
                        child: Text(
                          _currentIntervalIndex == 0
                              ? (isPlank
                                    ? 'PULAR ALONGAMENTO INICIAL'
                                    : 'PULAR AQUECIMENTO')
                              : (isPlank
                                    ? 'PULAR ALONGAMENTO FINAL'
                                    : 'PULAR DESAQUECIMENTO'),
                          style: const TextStyle(
                            color: AppColors.onSurfaceVariant,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isBike || isPlank) ...[
                          Icon(
                            isPlank
                                ? Icons.fitness_center
                                : Icons.directions_bike,
                            size: 80,
                            color: AppColors.primaryContainer,
                          ),
                          const SizedBox(height: 16),
                        ],
                        Text(
                          workoutTypeText,
                          style: TextStyle(
                            color: isRunning
                                ? AppColors.primaryContainer
                                : AppColors.onSurfaceVariant,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Anybody',
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (isTreadmill &&
                            currentInterval.targetSpeedKph != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.primaryContainer.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Column(
                                  children: [
                                    const Text(
                                      'VELOCIDADE',
                                      style: TextStyle(
                                        color: AppColors.onSurfaceVariant,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${currentInterval.targetSpeedKph!.toStringAsFixed(1)} km/h',
                                      style: const TextStyle(
                                        color: AppColors.primaryContainer,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'JetBrains Mono',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 24),
                                Column(
                                  children: [
                                    const Text(
                                      'INCLINAÇÃO',
                                      style: TextStyle(
                                        color: AppColors.onSurfaceVariant,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${(currentInterval.targetInclinePercent ?? 0).toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'JetBrains Mono',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (currentInterval.cue != null) ...[
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Text(
                                currentInterval.cue!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 12,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                          Text(
                            'Ritmo equivalente: ${_formatPace(currentInterval.targetPaceMinPerKm)} min/km',
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 11,
                              fontFamily: 'JetBrains Mono',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        // Display repetitions count, timer, or distance
                        if (currentInterval.repetitions != null) ...[
                          Text(
                            '${currentInterval.repetitions} reps',
                            style: const TextStyle(
                              color: AppColors.primaryContainer,
                              fontSize: 64,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'JetBrains Mono',
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: 240,
                            child: ElevatedButton.icon(
                              onPressed: _completeRepSet,
                              icon: const Icon(
                                Icons.check_circle_outline,
                                size: 28,
                              ),
                              label: const Text(
                                'SÉRIE CONCLUÍDA',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryContainer,
                                foregroundColor: AppColors.onPrimaryFixed,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 20,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 0,
                              ),
                            ),
                          ),
                        ] else if (currentInterval.durationSeconds != null)
                          Text(
                            _formatDuration(
                              (currentInterval.durationSeconds ?? 0) -
                                  _elapsedIntervalTime,
                            ),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 84,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'JetBrains Mono',
                            ),
                          )
                        else
                          Text(
                            '${_intervalDistance.toStringAsFixed(2)} / ${currentInterval.distanceKm?.toStringAsFixed(2)} km',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 52,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'JetBrains Mono',
                            ),
                          ),
                      ],
                    ),
                  ),

                  _buildNextUpPreview(widget.modality),
                  WorkoutControls(
                    isPaused: _isPaused,
                    onTogglePause: _togglePause,
                    onFinish: _finishWorkout,
                    onSkipPrevious: _skipPrevious,
                    onSkipNext: _skipNext,
                  ),
                ],
              ),
            ),
            if (_isLocked)
              Container(
                color: Colors.black87,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Text(
                            _formatDuration(_totalTime),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.normal,
                              fontFamily: 'JetBrains Mono',
                            ),
                          ),
                          Text(
                            ' / ${_formatDuration(_totalPlannedTime)}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 22,
                              fontFamily: 'JetBrains Mono',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 40),
                      if (currentInterval.repetitions != null)
                        Text(
                          '${currentInterval.repetitions} reps',
                          style: const TextStyle(
                            color: AppColors.primaryContainer,
                            fontSize: 72,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'JetBrains Mono',
                          ),
                        )
                      else if (currentInterval.durationSeconds != null)
                        Text(
                          _formatDuration(
                            (currentInterval.durationSeconds ?? 0) -
                                _elapsedIntervalTime,
                          ),
                          style: const TextStyle(
                            color: AppColors.primaryContainer,
                            fontSize: 96,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'JetBrains Mono',
                          ),
                        )
                      else
                        Text(
                          '${_intervalDistance.toStringAsFixed(2)} / ${currentInterval.distanceKm?.toStringAsFixed(2)} km',
                          style: const TextStyle(
                            color: AppColors.primaryContainer,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'JetBrains Mono',
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        workoutTypeText,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Anybody',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'INTERVALO ${_currentIntervalIndex + 1} / ${_activeIntervals.length}',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 16,
                          fontFamily: 'JetBrains Mono',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orangeAccent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'TELA BLOQUEADA',
                          style: TextStyle(
                            color: Colors.orangeAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            _buildLockButton(),
          ],
        ),
      ),
    );
  }
}
