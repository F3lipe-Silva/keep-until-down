import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart' hide ActivityType;
import 'package:vibration/vibration.dart';
import '../../theme/app_theme.dart';
import '../../models/workout.dart';
import '../../repositories/workout_repository.dart';
import '../../repositories/shoe_repository.dart';
import '../../models/workout_interval.dart';
import '../../models/activity_modality.dart';
import 'widgets/workout_controls.dart';
import 'workout_completed_screen.dart';
import 'widgets/live_map_view.dart';

class CorridaAtivaScreen extends StatefulWidget {
  final List<WorkoutInterval> intervals;
  final String title;
  final ActivityModality modality;
  final bool askStretching;

  const CorridaAtivaScreen({
    super.key,
    required this.intervals,
    required this.title,
    this.modality = ActivityModality.run,
    this.askStretching = true,
  });

  @override
  State<CorridaAtivaScreen> createState() => _CorridaAtivaScreenState();
}

enum StretchingOption { both, onlyInitial, onlyFinal, none }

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
  StreamSubscription<Position>? _positionStream;

  @override
  void initState() {
    super.initState();
    _initTts();
    _activeIntervals = List.from(widget.intervals);
    _totalPlannedTime = _activeIntervals.fold(0, (sum, i) => sum + (i.durationSeconds ?? 0));
    
    if (widget.askStretching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showStretchingSelectionDialog();
      });
    } else {
      if (widget.modality == ActivityModality.stationaryBike || widget.modality == ActivityModality.plank || widget.modality == ActivityModality.jumpRope) {
        _startIndoorTracking();
      } else {
        _checkLocationPermission();
      }
    }
  }

  void _showStretchingSelectionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.accessibility_new, color: AppColors.primaryContainer),
            SizedBox(width: 12),
            Text(
              'Alongamento / Aquecimento',
              style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody', fontSize: 16),
            ),
          ],
        ),
        content: const Text(
          'Escolha quais sessões de alongamento deseja incluir neste treino:',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          _buildOptionButton('AMBOS (INICIAL E FINAL)', StretchingOption.both),
          _buildOptionButton('APENAS INICIAL', StretchingOption.onlyInitial),
          _buildOptionButton('APENAS FINAL', StretchingOption.onlyFinal),
          _buildOptionButton('NENHUM (SÓ TREINO)', StretchingOption.none),
        ],
      ),
    ).then((option) {
      final selectedOption = option ?? StretchingOption.both;
      setState(() {
        _setupIntervals(selectedOption);
      });
      
      if (widget.modality == ActivityModality.stationaryBike || widget.modality == ActivityModality.plank || widget.modality == ActivityModality.jumpRope) {
        _startIndoorTracking();
      } else {
        _checkLocationPermission();
      }
    });
  }

  Widget _buildOptionButton(String text, StretchingOption option) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: option == StretchingOption.both 
              ? AppColors.primaryContainer 
              : AppColors.surfaceContainer,
          foregroundColor: option == StretchingOption.both 
              ? AppColors.onPrimaryFixed 
              : AppColors.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onPressed: () => Navigator.of(context).pop(option),
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.5),
        ),
      ),
    );
  }

  bool _hasInitialStretching(List<WorkoutInterval> intervals) {
    if (intervals.isEmpty) return false;
    final first = intervals.first;
    return first.type == ActivityType.walk && (first.durationSeconds == 300 || first.durationSeconds == 60 || first.durationSeconds == 120);
  }

  bool _hasFinalStretching(List<WorkoutInterval> intervals) {
    if (intervals.length < 2) return false;
    final last = intervals.last;
    return last.type == ActivityType.walk && (last.durationSeconds == 300 || last.durationSeconds == 60 || last.durationSeconds == 120);
  }

  void _setupIntervals(StretchingOption option) {
    List<WorkoutInterval> list = List.from(widget.intervals);
    final bool hasInitial = _hasInitialStretching(list);
    final bool hasFinal = _hasFinalStretching(list);

    if (hasInitial && (option == StretchingOption.onlyFinal || option == StretchingOption.none)) {
      list.removeAt(0);
    }
    if (hasFinal && (option == StretchingOption.onlyInitial || option == StretchingOption.none)) {
      list.removeLast();
    }

    final stretchDuration = widget.modality == ActivityModality.plank ? 60 : (widget.modality == ActivityModality.jumpRope ? 120 : 300);
    final bool nowHasInitial = _hasInitialStretching(list);
    final bool nowHasFinal = _hasFinalStretching(list);

    if (!nowHasInitial && (option == StretchingOption.both || option == StretchingOption.onlyInitial)) {
      list.insert(0, WorkoutInterval(type: ActivityType.walk, durationSeconds: stretchDuration));
    }
    if (!nowHasFinal && (option == StretchingOption.both || option == StretchingOption.onlyFinal)) {
      list.add(WorkoutInterval(type: ActivityType.walk, durationSeconds: stretchDuration));
    }

    _activeIntervals = list;
    _totalPlannedTime = _activeIntervals.fold(0, (sum, i) => sum + (i.durationSeconds ?? 0));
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
    String totalTimeSpeech = "$totalMinutes minuto${totalMinutes != 1 ? 's' : ''}";
    if (totalRemainingSeconds > 0) {
      totalTimeSpeech += " e $totalRemainingSeconds segundo${totalRemainingSeconds != 1 ? 's' : ''}";
    }

    final message = "Quilômetro $km concluído. Ritmo de $paceSpeech por quilômetro. Tempo total de $totalTimeSpeech.";
    await _tts.speak(message);
  }

  Future<void> _checkLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
      _startTracking();
    }
  }

  void _startTracking() {
    _speakInterval(_activeIntervals[0]);
    _startTimer();
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5),
    ).listen((Position position) {
      if (!_isPaused) {
        _path.add({'lat': position.latitude, 'lng': position.longitude});
        if (_lastPosition != null) {
          final distanceInMeters = Geolocator.distanceBetween(
            _lastPosition!.latitude, _lastPosition!.longitude,
            position.latitude, position.longitude,
          );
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
              final double splitTime = (_totalTime - _lastSplitTotalSeconds).toDouble();
              _splits.add(splitTime);
              _lastSplitTotalSeconds = _totalTime;
              
              _announceSplit(splitNum, splitTime);
              Vibration.vibrate(pattern: [0, 200, 100, 200]);
            }
          });
        }
        _lastPosition = position;
      }
    });
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isPaused) {
        setState(() {
          _totalTime++;
          _elapsedIntervalTime++;
          
          // Recalculate pace every second based on total time
          if (_distance > 0) {
            _pace = (_totalTime / 60.0) / _distance;
          }
          
          final currentInterval = _activeIntervals[_currentIntervalIndex];
          bool intervalFinished = false;

          // Check for halfway (only for time/distance intervals)
          if (!_halfwayAnnounced && currentInterval.repetitions == null) {
            if (currentInterval.durationSeconds != null) {
              if (_elapsedIntervalTime >= (currentInterval.durationSeconds! / 2)) {
                _halfwayAnnounced = true;
                _tts.speak("Metade do intervalo concluída");
              }
            } else if (currentInterval.distanceKm != null) {
              if (_intervalDistance >= (currentInterval.distanceKm! / 2)) {
                _halfwayAnnounced = true;
                _tts.speak("Metade do intervalo concluída");
              }
            }
          }

          if (currentInterval.repetitions != null) {
            // Reps-based intervals are manually completed by the user
            intervalFinished = false;
          } else if (currentInterval.durationSeconds != null) {
            intervalFinished = _elapsedIntervalTime >= currentInterval.durationSeconds!;
          } else if (currentInterval.distanceKm != null) {
            intervalFinished = _intervalDistance >= currentInterval.distanceKm!;
          }
          
          if (intervalFinished) {
            if (_currentIntervalIndex < _activeIntervals.length - 1) {
              _currentIntervalIndex++;
              _elapsedIntervalTime = 0;
              _intervalDistance = 0.0; // Reset interval distance
              _halfwayAnnounced = false; // Reset
              
              _speakInterval(_activeIntervals[_currentIntervalIndex]);
              Vibration.vibrate(duration: 500); // Trigger robust vibration
            } else {
              _completeWorkout();
            }
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionStream?.cancel();
    _tts.stop();
    super.dispose();
  }

  void _togglePause() => setState(() => _isPaused = !_isPaused);

  void _completeRepSet() {
    setState(() {
      if (_currentIntervalIndex < _activeIntervals.length - 1) {
        _currentIntervalIndex++;
        _elapsedIntervalTime = 0;
        _intervalDistance = 0.0;
        _halfwayAnnounced = false;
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
        _intervalDistance = 0.0; // Reset interval distance
        _halfwayAnnounced = false; // Reset
        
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
        title: const Text('Pular Intervalo?', style: TextStyle(color: AppColors.primary)),
        content: const Text('Tem certeza que deseja pular este intervalo?', style: TextStyle(color: AppColors.onSurfaceVariant)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('CANCELAR')),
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
            child: const Text('PULAR', style: TextStyle(color: AppColors.primaryContainer)),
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
        title: const Text('Finalizar Treino', style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody')),
        content: const Text('Deseja salvar sua atividade ou descartar os dados do treino?', style: TextStyle(color: AppColors.onSurfaceVariant)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _confirmDiscardWorkout();
            },
            child: const Text('DESCARTAR', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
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
            child: const Text('SALVAR', style: TextStyle(color: AppColors.primaryContainer, fontWeight: FontWeight.bold)),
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
                style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody', fontSize: 18),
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
            child: const Text('VOLTAR AO TREINO', style: TextStyle(color: AppColors.primaryContainer, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _completeWorkout(isPartial: true);
            },
            child: const Text('SALVAR MESMO ASSIM', style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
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
        title: const Text('Descartar Treino?', style: TextStyle(color: Colors.redAccent, fontFamily: 'Anybody')),
        content: const Text('Tem certeza que deseja descartar este treino? Todos os dados serão perdidos permanentemente.', style: TextStyle(color: AppColors.onSurfaceVariant)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('DESCARTAR', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _completeWorkout({bool isPartial = false}) async {
    _timer?.cancel();
    _positionStream?.cancel();
    
    double finalDistance = _distance;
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

    // Check if it's a plan workout (has multiple intervals and is not just a single run interval)
    final isPlanWorkout = _activeIntervals.length > 1;

    final finalSplits = List<double>.from(_splits);
    if (!isBike && !isPlank && !isJumpRope && !isPushUp) {
      final double remainingDist = _distance - finalSplits.length;
      if (remainingDist > 0.01) {
        final double remainingTime = (_totalTime - _lastSplitTotalSeconds).toDouble();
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
    );
    
    await WorkoutRepository().addWorkout(workout);
    
    if (widget.modality == ActivityModality.run || widget.modality == ActivityModality.walk) {
      await ShoeRepository().loadShoes();
      await ShoeRepository().addMileageToActiveShoe(finalDistance);
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => WorkoutCompletedScreen(workout: workout)),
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
        title: const Text('Dados da Ergométrica', style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Insira a distância total percorrida indicada no painel da bicicleta:', style: TextStyle(color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 16),
            TextField(
              controller: distController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: AppColors.primary, fontFamily: 'JetBrains Mono'),
              decoration: const InputDecoration(
                labelText: 'Distância',
                suffixText: 'km',
                labelStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.outlineVariant)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primaryContainer)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop({'distance': 0.0});
            },
            child: const Text('PULAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () {
              final double d = double.tryParse(distController.text) ?? 0.0;
              Navigator.of(context).pop({'distance': d});
            },
            child: const Text('SALVAR', style: TextStyle(color: AppColors.primaryContainer, fontWeight: FontWeight.bold)),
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

  @override
  Widget build(BuildContext context) {
    final currentInterval = _activeIntervals[_currentIntervalIndex];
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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          if (!isBike && !isPlank && !isJumpRope && !isPushUp && _showMap) LiveMapView(path: _path),
          if (!isBike && !isPlank && !isJumpRope && !isPushUp && _showMap) Container(color: AppColors.background.withValues(alpha: 0.6)), // Overlay
          Column(
            children: [
              const SizedBox(height: 50),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('INTERVAL ${_currentIntervalIndex + 1} / ${_activeIntervals.length}', 
                          style: const TextStyle(color: AppColors.primaryContainer, fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'JetBrains Mono')),
                        if (!isBike && !isPlank && !isJumpRope && !isPushUp)
                          IconButton(
                            icon: Icon(_showMap ? Icons.map : Icons.map_outlined, color: AppColors.primary),
                            onPressed: () => setState(() => _showMap = !_showMap),
                          )
                        else
                          Icon(isPlank ? Icons.fitness_center : (isJumpRope ? Icons.bolt : (isPushUp ? Icons.accessibility_new : Icons.directions_bike)), color: AppColors.primaryContainer),
                        Text('${_formatDuration(_totalTime)} / ${_formatDuration(_totalPlannedTime)}', 
                          style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 14, fontFamily: 'JetBrains Mono')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        if (isBike || isPlank) ...[
                          Text('${(_totalTime * (isBike ? 0.15 : 0.08)).toStringAsFixed(0)} kcal', style: const TextStyle(color: AppColors.onSurface, fontSize: 20, fontWeight: FontWeight.bold)),
                          Text(isPlank ? 'Prancha Core' : 'Indoor Estático', style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 16, fontFamily: 'Anybody', fontWeight: FontWeight.bold)),
                        ] else if (isPushUp || isJumpRope) ...[
                          Text(_formatDuration(_totalTime), style: const TextStyle(color: AppColors.onSurface, fontSize: 20, fontWeight: FontWeight.bold)),
                          Text(isPushUp ? 'Flexão' : 'Corda', style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 16, fontFamily: 'Anybody', fontWeight: FontWeight.bold)),
                        ] else ...[
                          Text('${_distance.toStringAsFixed(2)} km', style: const TextStyle(color: AppColors.onSurface, fontSize: 20, fontWeight: FontWeight.bold)),
                          Text('${_formatPace(_pace)} min/km', style: const TextStyle(color: AppColors.onSurface, fontSize: 20, fontWeight: FontWeight.bold)),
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
                      ? _elapsedIntervalTime / currentInterval.durationSeconds!
                      : _intervalDistance / (currentInterval.distanceKm ?? 1.0),
                  color: isRunning ? AppColors.primaryContainer : AppColors.outlineVariant,
                ),
              // Only show Skip button if it's a warm-up or cool-down interval
              if (_activeIntervals.length > 1 &&
                  ((_currentIntervalIndex == 0 && currentInterval.type == ActivityType.walk && (isPlank || isPushUp || isJumpRope ? currentInterval.durationSeconds == 60 || currentInterval.durationSeconds == 120 : currentInterval.durationSeconds == 300)) ||
                   (_currentIntervalIndex == _activeIntervals.length - 1 && currentInterval.type == ActivityType.walk && (isPlank || isPushUp || isJumpRope ? currentInterval.durationSeconds == 60 || currentInterval.durationSeconds == 120 : currentInterval.durationSeconds == 300))))
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextButton(
                    onPressed: _skipInterval,
                    child: Text(_currentIntervalIndex == 0 ? (isPlank ? 'PULAR ALONGAMENTO INICIAL' : 'PULAR AQUECIMENTO') : (isPlank ? 'PULAR ALONGAMENTO FINAL' : 'PULAR DESAQUECIMENTO'), 
                      style: const TextStyle(color: AppColors.onSurfaceVariant, decoration: TextDecoration.underline)),
                  ),
                ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isBike || isPlank) ...[
                      Icon(isPlank ? Icons.fitness_center : Icons.directions_bike, size: 80, color: AppColors.primaryContainer),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      workoutTypeText,
                      style: TextStyle(
                        color: isRunning ? AppColors.primaryContainer : AppColors.onSurfaceVariant, 
                        fontSize: 36, 
                        fontWeight: FontWeight.bold, 
                        fontFamily: 'Anybody'
                      )
                    ),
                    const SizedBox(height: 10),
                    // Display repetitions count, timer, or distance
                    if (currentInterval.repetitions != null) ...[
                      Text('${currentInterval.repetitions} reps', style: const TextStyle(color: AppColors.primaryContainer, fontSize: 64, fontWeight: FontWeight.bold, fontFamily: 'JetBrains Mono')),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 240,
                        child: ElevatedButton.icon(
                          onPressed: _completeRepSet,
                          icon: const Icon(Icons.check_circle_outline, size: 28),
                          label: const Text('SÉRIE CONCLUÍDA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryContainer,
                            foregroundColor: AppColors.onPrimaryFixed,
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ] else if (currentInterval.durationSeconds != null)
                        Text(_formatDuration((currentInterval.durationSeconds ?? 0) - _elapsedIntervalTime), style: const TextStyle(color: AppColors.primary, fontSize: 84, fontWeight: FontWeight.bold, fontFamily: 'JetBrains Mono'))
                    else
                        Text('${_intervalDistance.toStringAsFixed(2)} / ${currentInterval.distanceKm?.toStringAsFixed(2)} km', style: const TextStyle(color: AppColors.primary, fontSize: 52, fontWeight: FontWeight.bold, fontFamily: 'JetBrains Mono')),
                    ],
                    ),
                    ),

              WorkoutControls(
                isPaused: _isPaused,
                onTogglePause: _togglePause,
                onFinish: _finishWorkout,
                onSkipPrevious: _skipPrevious,
                onSkipNext: _skipNext,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
