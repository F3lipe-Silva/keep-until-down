import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/activity_modality.dart';
import '../../models/gym_workout.dart';
import '../../models/weekly_routine.dart';
import '../../models/workout.dart';
import '../../models/workout_interval.dart';
import '../../navigation/main_navigation.dart';
import '../../repositories/goal_repository.dart';
import '../../repositories/gym_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../repositories/weekly_routine_repository.dart';
import '../../repositories/workout_repository.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';
import '../academia/active_gym_screen.dart';
import '../corrida_ativa/corrida_ativa_screen.dart';
import '../rotina/cardio_plan_helper.dart';
import '../../widgets/profile_avatar_button.dart';
import '../../widgets/sync_status_indicator.dart';
import 'widgets/weekly_streak_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static bool _sundayAlertShown = false;

  @override
  void initState() {
    super.initState();
    GoalRepository().addListener(_handleGoalChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          !_sundayAlertShown &&
          DateTime.now().weekday == DateTime.sunday) {
        _sundayAlertShown = true;
        NotificationService.showSundayAlert();
      }
    });
  }

  void _handleGoalChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    GoalRepository().removeListener(_handleGoalChanged);
    super.dispose();
  }

  Future<void> _loadData() async {
    await Future.wait([
      ProfileRepository().load(),
      WorkoutRepository().loadWorkouts(),
      GoalRepository().loadGoal(),
      WeeklyRoutineRepository().load(),
    ]);
    if (mounted) setState(() {});
  }

  String _shortDuration(int seconds) {
    final minutes = seconds ~/ 60;
    if (minutes < 60) return '${minutes}min';
    final hours = minutes ~/ 60;
    return minutes % 60 == 0 ? '${hours}h' : '${hours}h ${minutes % 60}m';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final workouts = WorkoutRepository().workouts;
    final weekly = workouts
        .where((w) => !w.date.isBefore(monday) && w.date.isBefore(tomorrow))
        .toList();
    final weeklyKm = weekly.fold<double>(
      0,
      (sum, w) => sum + (w.distance ?? 0),
    );
    final weeklySeconds = weekly.fold<int>(0, (sum, w) => sum + w.totalSeconds);
    // Rotina usa 0 = domingo; DateTime usa 7 = domingo.
    final restWeekdays = WeeklyRoutineRepository().routineDays
        .where((day) => day.type == 'rest')
        .map((day) => day.dayIndex == 0 ? DateTime.sunday : day.dayIndex)
        .toSet();
    final latest = workouts.isEmpty
        ? null
        : (workouts.toList()..sort((a, b) => b.date.compareTo(a.date))).first;
    final name = ProfileRepository().name.trim();
    const days = [
      'Segunda',
      'Terça',
      'Quarta',
      'Quinta',
      'Sexta',
      'Sábado',
      'Domingo',
    ];
    const months = [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: AppColors.primaryContainer,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${days[now.weekday - 1]}, ${now.day} de ${months[now.month - 1]}',
                          style: const TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          name.isEmpty
                              ? 'Seu treino, seu ritmo.'
                              : 'Olá, $name',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontFamily: 'Anybody',
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [SyncStatusIndicator(), ProfileAvatarButton()],
                  ),
                ],
              ),
              const SizedBox(height: 28),
              _buildTodayCard(),
              const SizedBox(height: 28),
              const _SectionLabel('Nesta semana'),
              const SizedBox(height: 12),
              Row(
                children: [
                  _StatTile(
                    label: 'Treinos',
                    value: '${weekly.length}',
                    icon: Icons.check_circle_outline,
                  ),
                  const SizedBox(width: 8),
                  _StatTile(
                    label: 'Distância',
                    value: '${weeklyKm.toStringAsFixed(1)} km',
                    icon: Icons.route_outlined,
                  ),
                  const SizedBox(width: 8),
                  _StatTile(
                    label: 'Tempo',
                    value: _shortDuration(weeklySeconds),
                    icon: Icons.schedule_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              WeeklyStreakCard(
                workouts: weekly,
                today: now,
                restWeekdays: restWeekdays,
                weeklyTarget: GoalRepository().weeklyTrainingDays,
              ),
              if (GoalRepository().isDistanceGoalEnabled) ...[
                const SizedBox(height: 12),
                _buildGoalCard(weeklyKm),
              ],
              const SizedBox(height: 28),
              const _SectionLabel('Acesso rápido'),
              const SizedBox(height: 12),
              Row(
                children: [
                  _quickLink(
                    Icons.fitness_center_outlined,
                    'Academia',
                    () =>
                        _startWorkoutForModality(context, ActivityModality.gym),
                  ),
                  const SizedBox(width: 8),
                  _quickLink(
                    Icons.directions_run_outlined,
                    'Corrida',
                    () =>
                        _startWorkoutForModality(context, ActivityModality.run),
                  ),
                  const SizedBox(width: 8),
                  _quickLink(
                    Icons.calendar_month_outlined,
                    'Rotina',
                    _openRoutine,
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const _SectionLabel('Última atividade'),
              const SizedBox(height: 12),
              _buildLastActivity(latest),
            ],
          ),
        ),
      ),
    );
  }

  void _openRoutine() {
    context.findAncestorStateOfType<MainNavigationState>()?.setIndex(1);
  }

  Widget _buildTodayCard() {
    final routine = WeeklyRoutineRepository().getTodayRoutine();
    final canStart = routine.type == 'gym' || routine.type == 'cardio';
    final details = <String>[
      if (routine.planTitle != null && routine.planTitle!.isNotEmpty)
        routine.planTitle!,
      if (routine.targetKm != null && routine.targetKm! > 0)
        '${routine.targetKm} km previstos',
      if (routine.targetMinutes != null && routine.targetMinutes! > 0)
        '${routine.targetMinutes} min previstos',
      if (routine.notes != null && routine.notes!.trim().isNotEmpty)
        routine.notes!.trim(),
    ];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primaryContainer.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TREINO DE HOJE',
            style: TextStyle(
              color: AppColors.primaryContainer,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                routine.type == 'gym'
                    ? Icons.fitness_center_outlined
                    : routine.type == 'rest'
                    ? Icons.bedtime_outlined
                    : Icons.directions_run_outlined,
                color: AppColors.primaryContainer,
                size: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  routine.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              details.join(' • '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: canStart
                  ? () => _startRoutineWorkout(context, routine)
                  : _openRoutine,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryFixed,
              ),
              icon: Icon(
                canStart
                    ? Icons.play_arrow_rounded
                    : Icons.calendar_today_outlined,
                size: 19,
              ),
              label: Text(canStart ? 'Iniciar treino' : 'Ver rotina'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(double weeklyKm) {
    final goal = GoalRepository().weeklyGoalKm;
    final progress = goal > 0 ? (weeklyKm / goal).clamp(0.0, 1.0) : 0.0;
    final remaining = (goal - weeklyKm).clamp(0.0, double.infinity);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Meta de distância',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: _showEditGoalDialog,
                tooltip: 'Editar meta semanal',
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 19,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            '${weeklyKm.toStringAsFixed(1)} de ${goal.toStringAsFixed(1)} km',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppColors.surfaceVariant,
              color: AppColors.primaryContainer,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            remaining == 0
                ? 'Meta alcançada!'
                : 'Faltam ${remaining.toStringAsFixed(1)} km para a meta da semana',
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickLink(IconData icon, String title, VoidCallback onTap) =>
      Expanded(
        child: Material(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 4),
              child: Column(
                children: [
                  Icon(icon, size: 24, color: AppColors.primaryContainer),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _buildLastActivity(Workout? last) {
    if (last == null) {
      return const _SimpleCard(
        child: Text(
          'Nenhum treino registrado ainda.\nSeu próximo treino aparecerá aqui.',
          style: TextStyle(color: AppColors.onSurfaceVariant, height: 1.5),
        ),
      );
    }
    final date =
        '${last.date.day.toString().padLeft(2, '0')}/'
        '${last.date.month.toString().padLeft(2, '0')}/${last.date.year}';
    final meta = [
      date,
      if (last.totalSeconds > 0) _shortDuration(last.totalSeconds),
      if ((last.distance ?? 0) > 0) '${last.distance!.toStringAsFixed(1)} km',
    ];
    return _SimpleCard(
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline,
            color: AppColors.primaryContainer,
            size: 26,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  last.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  meta.join(' • '),
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startWorkoutForModality(
    BuildContext context,
    ActivityModality modality,
  ) async {
    HapticFeedback.mediumImpact();
    if (modality == ActivityModality.gym) {
      final sheets = GymRepository().sheets;
      if (sheets.isEmpty) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceContainerHigh,
            title: const Text(
              'Ficha de Treino Necessária',
              style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
            ),
            content: const Text(
              'Você precisa criar pelo menos uma Ficha de Treino na aba Academia antes de iniciar um treino de academia!',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'OK',
                  style: TextStyle(color: AppColors.primaryContainer),
                ),
              ),
            ],
          ),
        );
      } else {
        Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (context) => ActiveGymScreen(sheet: sheets.first),
              ),
            )
            .then((_) => _loadData());
      }
    } else {
      String title = 'Treino';
      List<WorkoutInterval> intervals = [];

      switch (modality) {
        case ActivityModality.run:
          title = 'Corrida Livre';
          intervals = [
            WorkoutInterval(type: ActivityType.run, durationSeconds: 1800),
          ];
          break;
        case ActivityModality.walk:
          title = 'Caminhada Livre';
          intervals = [
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 1800),
          ];
          break;
        case ActivityModality.stationaryBike:
          title = 'Pedal Estacionário';
          intervals = [
            WorkoutInterval(type: ActivityType.run, durationSeconds: 1800),
          ];
          break;
        case ActivityModality.plank:
          title = 'Prancha de Sobrevivência';
          intervals = [
            WorkoutInterval(type: ActivityType.run, durationSeconds: 300),
          ];
          break;
        case ActivityModality.jumpRope:
          title = 'Sessão de Corda';
          intervals = [
            WorkoutInterval(type: ActivityType.run, durationSeconds: 600),
          ];
          break;
        case ActivityModality.pushUp:
          title = 'Sessão de Calistenia';
          intervals = [
            WorkoutInterval(type: ActivityType.run, durationSeconds: 600),
          ];
          break;
        default:
          title = 'Treino Ativo';
          intervals = [
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 1800),
          ];
      }

      final stretched = await CorridaAtivaScreen.showPreWorkoutDialog(
        context,
        title,
        intervals,
        modality,
      );
      if (stretched == null || !context.mounted) return;
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (context) => CorridaAtivaScreen(
                title: title,
                modality: modality,
                intervals: stretched,
                askStretching: false,
              ),
            ),
          )
          .then((_) => _loadData());
    }
  }

  void _showEditGoalDialog() {
    final controller = TextEditingController(
      text: GoalRepository().weeklyGoalKm.toStringAsFixed(0),
    );
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Ajustar Meta Semanal',
          style: TextStyle(color: AppColors.primary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Defina sua meta de distância para esta semana (km):',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                color: AppColors.primary,
                fontFamily: 'JetBrains Mono',
              ),
              decoration: const InputDecoration(
                suffixText: 'km',
                suffixStyle: TextStyle(color: AppColors.onSurfaceVariant),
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
            onPressed: () async {
              await GoalRepository().setDistanceGoalEnabled(false);
              if (context.mounted) {
                Navigator.of(context).pop();
                setState(() {});
              }
            },
            child: const Text(
              'DESATIVAR META',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () async {
              final newGoal = double.tryParse(controller.text);
              if (newGoal != null && newGoal > 0) {
                await GoalRepository().setWeeklyGoal(newGoal);
                await GoalRepository().setDistanceGoalEnabled(true);
                if (context.mounted) {
                  Navigator.of(context).pop();
                  setState(() {});
                }
              }
            },
            child: const Text(
              'SALVAR',
              style: TextStyle(color: AppColors.primaryContainer),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startRoutineWorkout(
    BuildContext context,
    WeeklyRoutineDay day,
  ) async {
    HapticFeedback.mediumImpact();
    if (day.type == 'gym') {
      final sheets = GymRepository().sheets;
      GymWorkoutSheet? selectedSheet;
      try {
        selectedSheet = sheets.firstWhere((s) => s.id == day.gymSheetId);
      } catch (_) {
        if (sheets.isNotEmpty) {
          selectedSheet = sheets.first;
        }
      }

      if (selectedSheet == null) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceContainerHigh,
            title: const Text(
              'Ficha Necessária',
              style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
            ),
            content: const Text(
              'Você precisa criar uma Ficha de Treino na aba Academia antes de iniciar!',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'OK',
                  style: TextStyle(color: AppColors.primaryContainer),
                ),
              ),
            ],
          ),
        );
        return;
      }

      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (context) => ActiveGymScreen(sheet: selectedSheet!),
            ),
          )
          .then((_) => _loadData());
    } else if (day.type == 'cardio') {
      ActivityModality modality = ActivityModality.run;

      switch (day.cardioType) {
        case 'walk':
          modality = ActivityModality.walk;
          break;
        case 'bike':
          modality = ActivityModality.stationaryBike;
          break;
        case 'plank':
          modality = ActivityModality.plank;
          break;
        case 'jumprope':
          modality = ActivityModality.jumpRope;
          break;
        case 'pushup':
          modality = ActivityModality.pushUp;
          break;
        default:
          modality = ActivityModality.run;
      }

      // Try plan-based workout
      final planInfo = findPlanByTitle(day.planTitle);
      final session = (planInfo != null)
          ? findSessionInPlan(
              planInfo.plan,
              day.planWeekIndex,
              day.planSessionIndex,
            )
          : null;

      List<WorkoutInterval> intervals = [];
      String title = day.title;

      if (session != null) {
        title = 'Semana ${(day.planWeekIndex ?? 0) + 1} - ${session.title}';
        intervals = session.intervals;
        modality = session.modality;
      } else if (day.targetKm != null && day.targetKm! > 0) {
        intervals = [
          WorkoutInterval(type: ActivityType.run, distanceKm: day.targetKm),
        ];
      } else {
        int seconds = (day.targetMinutes ?? 30) * 60;
        intervals = [
          WorkoutInterval(type: ActivityType.run, durationSeconds: seconds),
        ];
      }

      final stretched = await CorridaAtivaScreen.showPreWorkoutDialog(
        context,
        title,
        intervals,
        modality,
      );
      if (stretched == null || !context.mounted) return;
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (context) => CorridaAtivaScreen(
                title: title,
                modality: modality,
                intervals: stretched,
                askStretching: false,
              ),
            ),
          )
          .then((_) => _loadData());
    }
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  const _SectionLabel(this.title);

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      color: AppColors.primary,
      fontSize: 17,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primaryContainer),
          const SizedBox(height: 15),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SimpleCard extends StatelessWidget {
  final Widget child;
  const _SimpleCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}
