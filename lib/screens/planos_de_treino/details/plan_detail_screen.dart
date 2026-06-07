import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../models/workout_interval.dart';
import '../../corrida_ativa/corrida_ativa_screen.dart';
import '../../../repositories/workout_repository.dart';
import '../../../models/activity_modality.dart';

import '../../../models/training_plan.dart';

class PlanDetailScreen extends StatefulWidget {
  final TrainingPlan plan;
  final int? initialWeekIndex;
  final int? initialSessionIndex;

  const PlanDetailScreen({
    super.key,
    required this.plan,
    this.initialWeekIndex,
    this.initialSessionIndex,
  });

  @override
  State<PlanDetailScreen> createState() => _PlanDetailScreenState();
}

class _PlanDetailScreenState extends State<PlanDetailScreen> {
  bool _autoOpened = false;

  @override
  void initState() {
    super.initState();
    _refreshHistory();
  }

  Future<void> _refreshHistory() async {
    await WorkoutRepository().loadWorkouts();
    if (mounted) {
      setState(() {});
      if (!_autoOpened &&
          widget.initialWeekIndex != null &&
          widget.initialSessionIndex != null &&
          widget.initialWeekIndex! < widget.plan.weeks.length) {
        _autoOpened = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _openSessionDialog(widget.initialWeekIndex!, widget.initialSessionIndex!);
        });
      }
    }
  }

  void _openSessionDialog(int weekIdx, int sessionIdx) {
    if (!mounted) return;
    if (weekIdx >= widget.plan.weeks.length) return;
    final week = widget.plan.weeks[weekIdx];
    if (sessionIdx >= week.workouts.length) return;
    final session = week.workouts[sessionIdx];

    if (!_isWorkoutUnlocked(weekIdx, sessionIdx)) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conclua o treino anterior para liberar este dia!'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    _showSessionDialog(week, sessionIdx, session, weekIdx);
  }

  void _confirmResetPlan(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text('Resetar Progresso', style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody')),
        content: const Text(
          'Tem certeza que deseja resetar o progresso deste plano? Isso apagará o histórico local dos treinos concluídos deste plano.',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await WorkoutRepository().removeWorkoutsByTitlePrefix('Semana ');
              _refreshHistory();
            },
            child: const Text('RESETAR', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  bool _isWorkoutCompleted(int weekNumber, String sessionTitle) {
    final searchTitle = 'Semana $weekNumber - $sessionTitle';
    return WorkoutRepository().workouts.any((w) => w.title == searchTitle);
  }

  bool _isWorkoutUnlocked(int weekIdx, int sessionIdx) {
    if (weekIdx == 0 && sessionIdx == 0) return true;

    final week = widget.plan.weeks[weekIdx];
    
    if (sessionIdx > 0) {
      final prevSession = week.workouts[sessionIdx - 1];
      return _isWorkoutCompleted(week.weekNumber, prevSession.title);
    } else {
      final prevWeek = widget.plan.weeks[weekIdx - 1];
      final lastSessionOfPrevWeek = prevWeek.workouts.last;
      return _isWorkoutCompleted(prevWeek.weekNumber, lastSessionOfPrevWeek.title);
    }
  }

  int _calculateTotalSeconds(List<WorkoutInterval> intervals) {
    return intervals.fold(0, (sum, interval) => sum + (interval.durationSeconds ?? 0));
  }

  Widget _buildTimelineItem(int index, int total, WorkoutInterval interval, ActivityModality modality) {
    final isFirst = index == 0;
    final isLast = index == total - 1;
    final isPlank = modality == ActivityModality.plank;
    final isJumpRope = modality == ActivityModality.jumpRope;
    final isPushUp = modality == ActivityModality.pushUp;
    
    final isWarmup = isFirst && interval.type == ActivityType.walk && (isPlank ? interval.durationSeconds == 60 : ((isJumpRope || isPushUp) ? interval.durationSeconds == 120 : interval.durationSeconds == 300));
    final isCooldown = isLast && interval.type == ActivityType.walk && (isPlank ? interval.durationSeconds == 60 : ((isJumpRope || isPushUp) ? interval.durationSeconds == 120 : interval.durationSeconds == 300));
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
        dotColor = isRun ? AppColors.primaryContainer : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else if (modality == ActivityModality.stationaryBike) {
        label = isRun ? 'Pedalada Forte' : 'Pedalada Leve';
        dotColor = isRun ? AppColors.primaryContainer : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else if (modality == ActivityModality.walk) {
        label = isRun ? 'Caminhada Rápida' : 'Caminhada';
        dotColor = isRun ? AppColors.primaryContainer : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else if (isJumpRope) {
        label = isRun ? 'Salto de Corda' : 'Descanso';
        dotColor = isRun ? AppColors.primaryContainer : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else if (isPushUp) {
        label = isRun ? 'Flexões' : 'Descanso';
        dotColor = isRun ? AppColors.primaryContainer : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      } else {
        label = isRun ? 'Corrida' : 'Caminhada / Trote';
        dotColor = isRun ? const Color(0xFFFC5200) : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      }
    }

    final String valStr = interval.repetitions != null
        ? '${interval.repetitions} reps'
        : (interval.durationSeconds != null
            ? '${(interval.durationSeconds! ~/ 60)}:${(interval.durationSeconds! % 60).toString().padLeft(2, '0')} min'
            : '${interval.distanceKm!.toStringAsFixed(2)} km');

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
                  )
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: isRun || isWarmup || isCooldown ? AppColors.primary : AppColors.onSurfaceVariant,
                    fontWeight: isRun || isWarmup || isCooldown ? FontWeight.bold : FontWeight.normal,
                    fontSize: 14,
                  ),
                ),
                Text(
                  valStr,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontFamily: 'JetBrains Mono',
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: Text(widget.plan.title, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primaryContainer),
            tooltip: 'Resetar Progresso',
            onPressed: () => _confirmResetPlan(context),
          )
        ],
      ),
      body: Column(
        children: [
          _buildPlanHeader(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              itemCount: widget.plan.weeks.length,
              itemBuilder: (context, index) {
                final week = widget.plan.weeks[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.2)),
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text('SEMANA ${week.weekNumber}', 
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                    subtitle: Text(week.focus, style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12)),
                    children: week.workouts.asMap().entries.map((entry) {
                      final sessionIdx = entry.key;
                      final session = entry.value;
                      
                      final isCompleted = _isWorkoutCompleted(week.weekNumber, session.title);
                      final isUnlocked = _isWorkoutUnlocked(index, sessionIdx);

                      Widget trailingIcon;
                      TextStyle titleStyle;

                      if (isCompleted) {
                        trailingIcon = const Icon(Icons.check_circle, color: AppColors.primaryContainer, size: 28);
                        titleStyle = const TextStyle(color: AppColors.onSurface);
                      } else if (isUnlocked) {
                        trailingIcon = const Icon(Icons.play_circle_fill, color: AppColors.primaryContainer, size: 28);
                        titleStyle = const TextStyle(color: AppColors.onSurface, fontWeight: FontWeight.bold);
                      } else {
                        trailingIcon = const Icon(Icons.lock_outline, color: AppColors.onSurfaceVariant, size: 22);
                        titleStyle = TextStyle(color: AppColors.onSurfaceVariant.withValues(alpha: 0.5));
                      }

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                        title: Text(session.title, style: titleStyle, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          'Total: ${(_calculateTotalSeconds(session.intervals) / 60).toStringAsFixed(0)} min',
                          style: TextStyle(
                            color: isUnlocked ? AppColors.primaryContainer : AppColors.onSurfaceVariant.withValues(alpha: 0.5), 
                            fontSize: 12,
                          ),
                        ),
                        trailing: trailingIcon,
                        onTap: isUnlocked
                          ? () => _showSessionDialog(week, sessionIdx, session, index)
                          : () {
                              ScaffoldMessenger.of(context).clearSnackBars();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Conclua o treino anterior para liberar este dia!'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showSessionDialog(Week week, int sessionIdx, WorkoutSession session, int weekIdx) {
    showDialog(
      context: context,
      builder: (context) {
        StretchingOption selectedOption = StretchingOption.both;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final adjustedIntervals = _setupIntervalsForOption(session.intervals, selectedOption, session.modality);
            final totalMin = (_calculateTotalSeconds(adjustedIntervals) / 60).toStringAsFixed(0);

            return Dialog(
              backgroundColor: AppColors.surfaceContainerHigh,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                            session.title.toUpperCase(),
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
                          session.modality == ActivityModality.stationaryBike
                              ? Icons.directions_bike
                              : (session.modality == ActivityModality.walk
                                  ? Icons.directions_walk
                                  : (session.modality == ActivityModality.plank
                                      ? Icons.fitness_center
                                      : (session.modality == ActivityModality.jumpRope
                                          ? Icons.bolt
                                          : (session.modality == ActivityModality.pushUp
                                              ? Icons.accessibility_new
                                              : Icons.directions_run)))),
                          color: AppColors.primaryContainer,
                          size: 28,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text('DURAÇÃO', style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                              const SizedBox(height: 4),
                              Text(
                                '$totalMin min',
                                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'JetBrains Mono'),
                              ),
                            ],
                          ),
                          Container(width: 1, height: 24, color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                          Column(
                            children: [
                              const Text('INTERVALOS', style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                              const SizedBox(height: 4),
                              Text(
                                '${adjustedIntervals.length}',
                                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'JetBrains Mono'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      'OPÇÕES DE ALONGAMENTO',
                      style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildStretchingSegment(context, setDialogState, 'Ambos', StretchingOption.both, selectedOption, () {
                            setDialogState(() => selectedOption = StretchingOption.both);
                          }),
                          const SizedBox(width: 8),
                          _buildStretchingSegment(context, setDialogState, 'Inicial', StretchingOption.onlyInitial, selectedOption, () {
                            setDialogState(() => selectedOption = StretchingOption.onlyInitial);
                          }),
                          const SizedBox(width: 8),
                          _buildStretchingSegment(context, setDialogState, 'Final', StretchingOption.onlyFinal, selectedOption, () {
                            setDialogState(() => selectedOption = StretchingOption.onlyFinal);
                          }),
                          const SizedBox(width: 8),
                          _buildStretchingSegment(context, setDialogState, 'Nenhum', StretchingOption.none, selectedOption, () {
                            setDialogState(() => selectedOption = StretchingOption.none);
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      'ROTEIRO DE INTERVALOS',
                      style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                    ),
                    const SizedBox(height: 12),

                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          children: adjustedIntervals.asMap().entries.map((entry) {
                            return _buildTimelineItem(entry.key, adjustedIntervals.length, entry.value, session.modality);
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.outlineVariant),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('CANCELAR', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              Navigator.pop(context);
                              await Navigator.of(context).push(MaterialPageRoute(builder: (context) => CorridaAtivaScreen(
                                title: 'Semana ${week.weekNumber} - ${session.title}',
                                intervals: adjustedIntervals,
                                modality: session.modality,
                                askStretching: false,
                              )));
                              _refreshHistory();
                            },
                            icon: const Icon(Icons.play_arrow, size: 20),
                            label: const Text('INICIAR', style: TextStyle(fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryContainer,
                              foregroundColor: AppColors.onPrimaryFixed,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

  Widget _buildPlanHeader() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Text(widget.plan.description, style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 16), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(20)),
            child: Text('${widget.plan.weeks.length} SEMANAS • 3 TREINOS/SEMANA', 
              style: const TextStyle(color: AppColors.primaryContainer, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.0)),
          ),
        ],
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

  List<WorkoutInterval> _setupIntervalsForOption(List<WorkoutInterval> originalIntervals, StretchingOption option, ActivityModality modality) {
    List<WorkoutInterval> list = List.from(originalIntervals);
    final bool hasInitial = _hasInitialStretching(list);
    final bool hasFinal = _hasFinalStretching(list);

    if (hasInitial && (option == StretchingOption.onlyFinal || option == StretchingOption.none)) {
      list.removeAt(0);
    }
    if (hasFinal && (option == StretchingOption.onlyInitial || option == StretchingOption.none)) {
      list.removeLast();
    }

    final stretchDuration = modality == ActivityModality.plank ? 60 : ((modality == ActivityModality.jumpRope || modality == ActivityModality.pushUp) ? 120 : 300);
    final bool nowHasInitial = _hasInitialStretching(list);
    final bool nowHasFinal = _hasFinalStretching(list);

    if (!nowHasInitial && (option == StretchingOption.both || option == StretchingOption.onlyInitial)) {
      list.insert(0, WorkoutInterval(type: ActivityType.walk, durationSeconds: stretchDuration));
    }
    if (!nowHasFinal && (option == StretchingOption.both || option == StretchingOption.onlyFinal)) {
      list.add(WorkoutInterval(type: ActivityType.walk, durationSeconds: stretchDuration));
    }

    return list;
  }

  Widget _buildStretchingSegment(
    BuildContext context,
    StateSetter setDialogState,
    String label,
    StretchingOption option,
    StretchingOption selectedOption,
    VoidCallback onTap,
  ) {
    final isSelected = option == selectedOption;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryContainer : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primaryContainer : AppColors.outlineVariant.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.onPrimaryFixed : AppColors.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
