import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../models/workout_interval.dart';
import '../../corrida_ativa/corrida_ativa_screen.dart';
import '../../../repositories/workout_repository.dart';
import '../../../models/training_plan.dart';
import 'session_workout_preview.dart';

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

enum _SessionAction { start, complete }

class _PlanDetailScreenState extends State<PlanDetailScreen> {
  bool _autoOpened = false;
  bool _adminUnlock = false;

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
          _openSessionDialog(
            widget.initialWeekIndex!,
            widget.initialSessionIndex!,
          );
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
    _showSessionDialog(week, sessionIdx, session, weekIdx);
  }

  void _confirmResetPlan(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Resetar Progresso',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
        ),
        content: const Text(
          'Tem certeza que deseja resetar o progresso deste plano? Isso apagará o histórico local dos treinos concluídos deste plano.',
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
            onPressed: () async {
              Navigator.of(context).pop();
              await WorkoutRepository().removeWorkoutsForPlan(widget.plan);
              _refreshHistory();
            },
            child: const Text(
              'RESETAR',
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

  bool _isWorkoutCompleted(int weekNumber, String sessionTitle) {
    final searchTitle = 'Semana $weekNumber - $sessionTitle';
    final session = widget.plan.weeks
        .firstWhere((week) => week.weekNumber == weekNumber)
        .workouts
        .firstWhere((workout) => workout.title == sessionTitle);
    return WorkoutRepository().isPlanSessionCompleted(
      planTitle: widget.plan.title,
      title: searchTitle,
      modality: session.modality,
    );
  }

  bool _isWorkoutUnlocked(int weekIdx, int sessionIdx) {
    if (_adminUnlock) return true;
    if (weekIdx == 0 && sessionIdx == 0) return true;

    final week = widget.plan.weeks[weekIdx];

    if (sessionIdx > 0) {
      final prevSession = week.workouts[sessionIdx - 1];
      return _isWorkoutCompleted(week.weekNumber, prevSession.title);
    } else {
      final prevWeek = widget.plan.weeks[weekIdx - 1];
      final lastSessionOfPrevWeek = prevWeek.workouts.last;
      return _isWorkoutCompleted(
        prevWeek.weekNumber,
        lastSessionOfPrevWeek.title,
      );
    }
  }

  (int weekIdx, int sessionIdx)? _findNextSessionIndex() {
    for (int w = 0; w < widget.plan.weeks.length; w++) {
      final week = widget.plan.weeks[w];
      for (int s = 0; s < week.workouts.length; s++) {
        final session = week.workouts[s];
        if (!_isWorkoutCompleted(week.weekNumber, session.title)) {
          return (w, s);
        }
      }
    }
    return null;
  }

  int _calculateTotalSeconds(List<WorkoutInterval> intervals) {
    return intervals.fold(
      0,
      (sum, interval) => sum + interval.plannedDurationSeconds,
    );
  }

  String _sessionSummary(WorkoutSession session) {
    final totalMinutes = (_calculateTotalSeconds(session.intervals) / 60)
        .round();
    final distanceWithoutSpeed = session.intervals
        .where((i) => i.distanceKm != null && i.targetSpeedKph == null)
        .fold<double>(0, (total, i) => total + i.distanceKm!);
    if (distanceWithoutSpeed > 0) {
      final timedSeconds = session.intervals.fold<int>(
        0,
        (total, i) => total + (i.durationSeconds ?? 0),
      );
      final distance = distanceWithoutSpeed
          .toStringAsFixed(1)
          .replaceAll('.', ',');
      return '${(timedSeconds / 60).round()} min + $distance km';
    }
    double maxSpeed = 0;
    double maxIncline = 0;
    var treadmill = false;

    for (final interval in session.intervals) {
      final speed = interval.targetSpeedKph;
      if (speed != null) {
        treadmill = true;
        if (speed > maxSpeed) maxSpeed = speed;
      }
      final incline = interval.targetInclinePercent;
      if (incline != null && incline > maxIncline) maxIncline = incline;
    }

    if (!treadmill) return 'Total: $totalMinutes min';

    final parts = <String>['Esteira', '$totalMinutes min'];
    if (maxSpeed > 0) parts.add('até ${maxSpeed.toStringAsFixed(1)} km/h');
    if (maxIncline > 0) {
      parts.add('inclinação até ${maxIncline.toStringAsFixed(1)}%');
    }
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: Text(
          widget.plan.title,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _adminUnlock
                  ? Icons.lock_open
                  : Icons.admin_panel_settings_outlined,
              color: _adminUnlock ? Colors.amber : AppColors.primaryContainer,
            ),
            tooltip: _adminUnlock
                ? 'Desativar modo admin'
                : 'Ativar modo admin (desbloquear tudo)',
            onPressed: () => setState(() => _adminUnlock = !_adminUnlock),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primaryContainer),
            tooltip: 'Resetar Progresso',
            onPressed: () => _confirmResetPlan(context),
          ),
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
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: AppColors.surfaceContainer,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.2),
                      ),
                    ),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                      title: Text(
                        'SEMANA ${week.weekNumber}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      subtitle: Text(
                        week.focus,
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      children: week.workouts.asMap().entries.map((entry) {
                        final sessionIdx = entry.key;
                        final session = entry.value;

                        final isCompleted = _isWorkoutCompleted(
                          week.weekNumber,
                          session.title,
                        );
                        final isUnlocked = _isWorkoutUnlocked(
                          index,
                          sessionIdx,
                        );
                        final next = _findNextSessionIndex();
                        final isNext =
                            next != null &&
                            next.$1 == index &&
                            next.$2 == sessionIdx;

                        Widget trailingIcon;
                        TextStyle titleStyle;
                        Color subtitleColor;
                        Color? tileBackground;

                        if (isCompleted) {
                          trailingIcon = const Icon(
                            Icons.check_circle,
                            color: AppColors.primaryContainer,
                            size: 28,
                          );
                          titleStyle = const TextStyle(
                            color: AppColors.onSurface,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: AppColors.onSurface,
                          );
                          subtitleColor = AppColors.primaryContainer;
                        } else if (isNext) {
                          trailingIcon = const Icon(
                            Icons.play_circle_fill,
                            color: AppColors.primaryContainer,
                            size: 32,
                          );
                          titleStyle = const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          );
                          subtitleColor = AppColors.primaryContainer;
                          tileBackground = AppColors.primaryContainer
                              .withValues(alpha: 0.08);
                        } else if (isUnlocked) {
                          trailingIcon = const Icon(
                            Icons.play_circle_fill,
                            color: AppColors.primaryContainer,
                            size: 28,
                          );
                          titleStyle = const TextStyle(
                            color: AppColors.onSurface,
                          );
                          subtitleColor = AppColors.primaryContainer;
                        } else {
                          trailingIcon = const Icon(
                            Icons.lock_outline,
                            color: AppColors.onSurfaceVariant,
                            size: 22,
                          );
                          titleStyle = const TextStyle(
                            color: AppColors.onSurfaceVariant,
                          );
                          subtitleColor = AppColors.onSurfaceVariant.withValues(
                            alpha: 0.5,
                          );
                        }

                        return Material(
                          color: tileBackground ?? Colors.transparent,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 4,
                            ),
                            title: Text(
                              session.title,
                              style: titleStyle,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              _sessionSummary(session),
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 12,
                              ),
                            ),
                            trailing: trailingIcon,
                            onTap: () => _showSessionDialog(
                              week,
                              sessionIdx,
                              session,
                              index,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSessionDialog(
    Week week,
    int sessionIdx,
    WorkoutSession session,
    int weekIdx,
  ) async {
    final completed = _isWorkoutCompleted(week.weekNumber, session.title);
    final action = await showModalBottomSheet<_SessionAction>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                fit: FlexFit.loose,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.onSurfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'SEMANA ${week.weekNumber} • ${week.focus}',
                        style: const TextStyle(
                          color: AppColors.primaryContainer,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        session.title,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (completed) ...[
                        const SizedBox(height: 8),
                        const Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: AppColors.primaryContainer,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Sessão já registrada',
                              style: TextStyle(
                                color: AppColors.primaryContainer,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 18),
                      SessionWorkoutPreview(session: session),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  border: Border(
                    top: BorderSide(
                      color: AppColors.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.onPrimaryFixed,
                        ),
                        onPressed: () =>
                            Navigator.pop(sheetContext, _SessionAction.start),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Iniciar treino'),
                      ),
                    ),
                    if (!completed) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.pop(
                            sheetContext,
                            _SessionAction.complete,
                          ),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Marcar como concluído'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (action == _SessionAction.complete) {
      await _completeManually(week, session);
      return;
    }
    if (action != _SessionAction.start) return;

    final isLocked =
        !_isWorkoutUnlocked(weekIdx, sessionIdx) &&
        !_isWorkoutCompleted(week.weekNumber, session.title);
    if (isLocked && mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.lock_outline, color: Colors.orangeAccent, size: 22),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Treino Trancado',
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
            'Este treino ainda não está liberado pois o treino anterior não foi concluído.\n\n'
            'Você pode realizá-lo fora da ordem do plano. As sessões anteriores continuarão pendentes.\n\n'
            'Deseja continuar mesmo assim?',
            style: TextStyle(color: AppColors.onSurfaceVariant, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(
                'CANCELAR',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orangeAccent,
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'INICIAR MESMO ASSIM',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }
    final title = 'Semana ${week.weekNumber} - ${session.title}';
    final adjusted = await CorridaAtivaScreen.showPreWorkoutDialog(
      context,
      title,
      session.intervals,
      session.modality,
    );
    if (adjusted == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CorridaAtivaScreen(
          title: title,
          planTitle: widget.plan.title,
          intervals: adjusted,
          modality: session.modality,
          askStretching: false,
        ),
      ),
    );
    await _refreshHistory();
  }

  Future<void> _completeManually(Week week, WorkoutSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirmar treino realizado'),
        content: const Text(
          'Você já realizou esta sessão? Vamos registrar a conclusão sem inventar tempo, distância ou dados do equipamento.',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Concluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final added = await WorkoutRepository().completePlanSessionManually(
      title: 'Semana ${week.weekNumber} - ${session.title}',
      modality: session.modality,
      planTitle: widget.plan.title,
    );
    if (!mounted) return;
    await _refreshHistory();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? 'Treino registrado como concluído.'
              : 'Essa sessão já estava concluída.',
        ),
      ),
    );
  }

  Widget _buildPlanHeader() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Text(
            widget.plan.description,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${widget.plan.weeks.length} SEMANAS • 3 TREINOS/SEMANA',
              style: const TextStyle(
                color: AppColors.primaryContainer,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
