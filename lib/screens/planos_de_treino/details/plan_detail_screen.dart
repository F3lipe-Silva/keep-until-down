import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../models/workout_interval.dart';
import '../../../models/workout.dart';
import '../../corrida_ativa/corrida_ativa_screen.dart';
import '../../../repositories/workout_repository.dart';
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
    if (_adminUnlock) return true;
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
    return intervals.fold(0, (sum, interval) => sum + (interval.durationSeconds ?? 0));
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
            icon: Icon(
              _adminUnlock ? Icons.lock_open : Icons.admin_panel_settings_outlined,
              color: _adminUnlock ? Colors.amber : AppColors.primaryContainer,
            ),
            tooltip: _adminUnlock ? 'Desativar modo admin' : 'Ativar modo admin (desbloquear tudo)',
            onPressed: () => setState(() => _adminUnlock = !_adminUnlock),
          ),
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
                      final next = _findNextSessionIndex();
                      final isNext = next != null && next.$1 == index && next.$2 == sessionIdx;

                      Widget trailingIcon;
                      TextStyle titleStyle;
                      Color subtitleColor;
                      Color? tileBackground;

                      if (isCompleted) {
                        trailingIcon = const Icon(Icons.check_circle, color: AppColors.primaryContainer, size: 28);
                        titleStyle = const TextStyle(
                          color: AppColors.onSurface,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: AppColors.onSurface,
                        );
                        subtitleColor = AppColors.primaryContainer;
                      } else if (isNext) {
                        trailingIcon = const Icon(Icons.play_circle_fill, color: AppColors.primaryContainer, size: 32);
                        titleStyle = const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 15);
                        subtitleColor = AppColors.primaryContainer;
                        tileBackground = AppColors.primaryContainer.withValues(alpha: 0.08);
                      } else if (isUnlocked) {
                        trailingIcon = const Icon(Icons.play_circle_fill, color: AppColors.primaryContainer, size: 28);
                        titleStyle = const TextStyle(color: AppColors.onSurface);
                        subtitleColor = AppColors.primaryContainer;
                      } else {
                        trailingIcon = const Icon(Icons.lock_outline, color: AppColors.onSurfaceVariant, size: 22);
                        titleStyle = const TextStyle(color: AppColors.onSurfaceVariant);
                        subtitleColor = AppColors.onSurfaceVariant.withValues(alpha: 0.5);
                      }

                      return Container(
                        decoration: tileBackground != null
                            ? BoxDecoration(color: tileBackground)
                            : null,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                          title: Text(session.title, style: titleStyle, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            'Total: ${(_calculateTotalSeconds(session.intervals) / 60).toStringAsFixed(0)} min',
                            style: TextStyle(color: subtitleColor, fontSize: 12),
                          ),
                          trailing: trailingIcon,
                          onTap: () => _showSessionDialog(week, sessionIdx, session, index),
                        ),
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

  Future<void> _showSessionDialog(Week week, int sessionIdx, WorkoutSession session, int weekIdx) async {
    final isLocked = !_isWorkoutUnlocked(weekIdx, sessionIdx) && !_isWorkoutCompleted(week.weekNumber, session.title);
    if (isLocked && mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.lock_outline, color: Colors.orangeAccent, size: 22),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Treino Trancado',
                  style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody', fontSize: 18),
                ),
              ),
            ],
          ),
          content: const Text(
            'Este treino ainda não está liberado pois o treino anterior não foi concluído.\n\n'
            'Ao iniciá-lo agora, os treinos anteriores serão marcados como concluídos automaticamente quando você finalizar este treino por completo.\n\n'
            'Deseja continuar mesmo assim?',
            style: TextStyle(color: AppColors.onSurfaceVariant, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orangeAccent,
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('INICIAR MESMO ASSIM', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }
    final title = 'Semana ${week.weekNumber} - ${session.title}';
    final adjusted = await CorridaAtivaScreen.showPreWorkoutDialog(
      context, title, session.intervals, session.modality,
    );
    if (adjusted == null || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => CorridaAtivaScreen(
        title: title,
        intervals: adjusted,
        modality: session.modality,
        askStretching: false,
      ),
    ));
    _refreshHistory();
    if (_isWorkoutCompleted(week.weekNumber, session.title) && mounted) {
      await _autoCompletePreviousSessions(weekIdx, sessionIdx);
    }
  }

  Future<void> _autoCompletePreviousSessions(int completedWeekIdx, int completedSessionIdx) async {
    bool madeChanges = false;
    for (int w = 0; w <= completedWeekIdx; w++) {
      final week = widget.plan.weeks[w];
      final limit = (w == completedWeekIdx) ? completedSessionIdx : week.workouts.length;
      for (int s = 0; s < limit; s++) {
        final session = week.workouts[s];
        if (_isWorkoutCompleted(week.weekNumber, session.title)) continue;
        final title = 'Semana ${week.weekNumber} - ${session.title}';
        final totalSeconds = _calculateTotalSeconds(session.intervals);
        final workout = Workout(
          title: title,
          date: DateTime.now().subtract(const Duration(days: 1)),
          totalSeconds: totalSeconds,
          path: const [],
          intervalsCompleted: session.intervals.length,
          totalIntervals: session.intervals.length,
          modality: session.modality,
        );
        await WorkoutRepository().addWorkout(workout);
        madeChanges = true;
      }
    }
    if (madeChanges) _refreshHistory();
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

}
