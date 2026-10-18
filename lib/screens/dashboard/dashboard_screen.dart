import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_theme.dart';
import '../../repositories/workout_repository.dart';
import '../../repositories/goal_repository.dart';
import '../../repositories/profile_repository.dart';
import '../corrida_ativa/corrida_ativa_screen.dart';
import '../../models/workout_interval.dart';
import '../../models/activity_modality.dart';
import '../../models/gym_workout.dart';
import 'widgets/bento_stats_grid.dart';
import 'widgets/weekly_momentum_chart.dart';
import 'widgets/progression_map.dart';
import '../../repositories/daily_challenge_repository.dart';
import '../../repositories/rank_repository.dart';
import '../../repositories/gym_repository.dart';
import '../academia/active_gym_screen.dart';
import '../../models/weekly_routine.dart';
import '../../repositories/weekly_routine_repository.dart';
import '../../services/notification_service.dart';
import '../rotina/cardio_plan_helper.dart';
import '../rotina/weekly_routine_screen.dart';
import '../../navigation/main_navigation.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkSundayAlert();
    });
  }

  Future<void> _loadData() async {
    await Future.wait([
      ProfileRepository().load(),
      WorkoutRepository().loadWorkouts(),
      GoalRepository().loadGoal(),
      WeeklyRoutineRepository().load(),
    ]);
    if (!mounted) return;
    setState(() {});
    _checkSundayAlert();
  }

  void _checkSundayAlert() {
    if (_sundayAlertShown) return;
    final now = DateTime.now();
    if (now.weekday != DateTime.sunday) return;
    _sundayAlertShown = true;
    NotificationService.showSundayAlert();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Row(
          children: [
            Icon(Icons.event_note, color: AppColors.primaryContainer),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'PLANEJAR A SEMANA',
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
          'Hoje é domingo! Hora de revisar e ajustar sua rotina de treinos da semana que vem.\n\n'
          'Verifique se os dias, horários e atividades estão corretos na aba Rotina.',
          style: TextStyle(color: AppColors.onSurfaceVariant, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'DEPOIS',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WeeklyRoutineScreen()),
              );
            },
            child: const Text(
              'VER ROTINA',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final workouts = WorkoutRepository().workouts;
    final totalDistance = workouts.fold(
      0.0,
      (sum, w) => sum + (w.distance ?? 0.0),
    );
    final totalTime = workouts.fold(0, (sum, w) => sum + w.totalSeconds);

    // Convert seconds to H and M
    final hours = totalTime ~/ 3600;
    final minutes = (totalTime % 3600) ~/ 60;
    final timeString = hours > 0 ? '${hours}H ${minutes}M' : '${minutes}M';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.primaryContainer,
        backgroundColor: AppColors.surfaceContainer,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0.0, 30.0 * (1.0 - value)),
                  child: child,
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 60),
                _buildGreeting(context),
                const SizedBox(height: 24),
                _buildTodayRoutineCard(context),
                const SizedBox(height: 24),
                _buildQuickAction(context),
                const SizedBox(height: 24),
                _buildWeeklyGoalCard(context),
                const SizedBox(height: 24),
                _buildDailyChallengeCard(context),
                const SizedBox(height: 24),
                _buildRankRecommendationCard(context),
                const SizedBox(height: 24),
                const BentoStatsGrid(),
                const SizedBox(height: 24),
                const WeeklyMomentumChart(),
                const SizedBox(height: 24),
                const ProgressionMap(),
                const SizedBox(height: 24),
                const Text(
                  'ESTATÍSTICAS GERAIS',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 16),
                _buildStatsRow(context, totalDistance, timeString),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _calculateWeeklyMileage() {
    final now = DateTime.now();
    // Start of the week (Monday)
    final startOfWeek = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));

    double weeklyMileage = 0.0;
    for (var w in WorkoutRepository().workouts) {
      if (w.date.isAfter(startOfWeek)) {
        weeklyMileage += w.distance ?? 0.0;
      }
    }
    return weeklyMileage;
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

  Widget _buildDailyChallengeCard(BuildContext context) {
    final challenge = DailyChallengeRepository().getChallengeForDate(
      DateTime.now(),
    );
    final workouts = WorkoutRepository().workouts;
    final isCompleted = DailyChallengeRepository().isChallengeCompletedForDate(
      DateTime.now(),
      workouts,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted
              ? AppColors.primaryContainer.withValues(alpha: 0.3)
              : const Color(0xFFFFD600).withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color:
                (isCompleted
                        ? AppColors.primaryContainer
                        : const Color(0xFFFFD600))
                    .withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.emoji_events,
                      color: isCompleted
                          ? AppColors.primaryContainer
                          : const Color(0xFFFFD600),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'DESAFIO DIÁRIO',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primary,
                          fontFamily: 'Anybody',
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.primaryContainer.withValues(alpha: 0.1)
                      : const Color(0xFFFFD600).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isCompleted
                        ? AppColors.primaryContainer.withValues(alpha: 0.3)
                        : const Color(0xFFFFD600).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isCompleted ? Icons.check : Icons.star_border,
                      size: 12,
                      color: isCompleted
                          ? AppColors.primaryContainer
                          : const Color(0xFFFFD600),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isCompleted ? 'CONCLUÍDO' : 'RECOMPENSA',
                      style: TextStyle(
                        color: isCompleted
                            ? AppColors.primaryContainer
                            : const Color(0xFFFFD600),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            challenge.title.toUpperCase(),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            challenge.description,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '+${challenge.bonusXP} XP BÔNUS',
                style: TextStyle(
                  color: isCompleted
                      ? AppColors.primaryContainer
                      : const Color(0xFFFFD600),
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Anybody',
                  fontSize: 12,
                ),
              ),
              if (!isCompleted)
                ElevatedButton(
                  onPressed: () =>
                      _startWorkoutForModality(context, challenge.modality),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD600),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'INICIAR',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRankRecommendationCard(BuildContext context) {
    final rec = RankRepository().getClosestLockedRank();
    if (rec == null) return const SizedBox.shrink();

    final modality = rec.missingXP.keys.first;
    final missingAmount = rec.missingXP.values.first;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.2),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.hub_outlined,
                color: AppColors.primaryContainer,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Flexible(
                child: Text(
                  'CAMINHO DA CONSTELAÇÃO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontFamily: 'Anybody',
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'PRÓXIMO RANK: ${rec.node.title.toUpperCase()}',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w900,
              fontFamily: 'Anybody',
              fontSize: 14,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: rec.progressFraction,
              backgroundColor: AppColors.surfaceVariant,
              color: AppColors.primaryContainer,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Falta pouco! Sugerimos fazer um treino de ${_getModalityName(modality)} (Faltam $missingAmount XP para desbloquear o rank).',
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _startWorkoutForModality(context, modality),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primaryContainer),
                foregroundColor: AppColors.primaryContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: Text(
                'TREINAR ${_getModalityName(modality).toUpperCase()}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getModalityName(ActivityModality modality) {
    switch (modality) {
      case ActivityModality.run:
        return 'Corrida';
      case ActivityModality.treadmill:
        return 'Esteira';
      case ActivityModality.walk:
        return 'Caminhada';
      case ActivityModality.stationaryBike:
        return 'Bicicleta';
      case ActivityModality.plank:
        return 'Prancha';
      case ActivityModality.jumpRope:
        return 'Pular Corda';
      case ActivityModality.pushUp:
        return 'Calistenia';
      case ActivityModality.gym:
        return 'Academia';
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

  Widget _buildWeeklyGoalCard(BuildContext context) {
    final weeklyGoal = GoalRepository().weeklyGoalKm;
    final weeklyMileage = _calculateWeeklyMileage();
    final progress = weeklyGoal > 0
        ? (weeklyMileage / weeklyGoal).clamp(0.0, 1.0)
        : 0.0;
    final progressPercent = (progress * 100).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'META SEMANAL',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AppColors.primaryContainer,
                  size: 18,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: _showEditGoalDialog,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: weeklyMileage.toStringAsFixed(1),
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const TextSpan(
                      text: ' de ',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                    TextSpan(
                      text: '${weeklyGoal.toStringAsFixed(0)} km',
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$progressPercent%',
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.outlineVariant.withValues(alpha: 0.3),
              color: AppColors.primaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreeting(BuildContext context) {
    final name = ProfileRepository().name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Olá, $name!',
          style: const TextStyle(
            color: AppColors.onSurface,
            fontSize: 32,
            fontWeight: FontWeight.bold,
            fontFamily: 'Anybody',
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Pronto para superar seus limites hoje?',
          style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildQuickAction(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            'INICIAR NOVA SESSÃO',
            style: TextStyle(
              color: AppColors.primaryContainer,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    final intervals = [
                      WorkoutInterval(
                        type: ActivityType.run,
                        durationSeconds: 1800,
                      ),
                    ];
                    final stretched =
                        await CorridaAtivaScreen.showPreWorkoutDialog(
                          context,
                          'Corrida Livre',
                          intervals,
                          ActivityModality.run,
                        );
                    if (stretched == null || !context.mounted) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => CorridaAtivaScreen(
                          title: 'Corrida Livre',
                          modality: ActivityModality.run,
                          intervals: stretched,
                          askStretching: false,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryFixed,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                  child: const Text(
                    'CORRIDA LIVRE',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(
    BuildContext context,
    double totalDistance,
    String timeString,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'DISTÂNCIA TOTAL',
                '${totalDistance.toStringAsFixed(1)} KM',
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                context,
                'TREINOS',
                '${WorkoutRepository().workouts.length}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildStatCard(context, 'TEMPO TOTAL', timeString, fullWidth: true),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value, {
    bool fullWidth = false,
  }) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              fontFamily: 'JetBrains Mono',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayRoutineCard(BuildContext context) {
    final todayRoutine = WeeklyRoutineRepository().getTodayRoutine();
    final typeColor = _getTodayRoutineColor(
      todayRoutine.type,
      todayRoutine.cardioType,
    );
    final typeIcon = _getTodayRoutineIcon(
      todayRoutine.type,
      todayRoutine.cardioType,
    );
    final isActionable =
        todayRoutine.type == 'gym' || todayRoutine.type == 'cardio';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActionable
              ? AppColors.primaryContainer.withValues(alpha: 0.3)
              : AppColors.outlineVariant.withValues(alpha: 0.15),
          width: isActionable ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(typeIcon, color: typeColor, size: 16),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'ROTINA DE HOJE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: typeColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                          fontFamily: 'JetBrains Mono',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (todayRoutine.type == 'rest')
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'DESCANSO',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'JetBrains Mono',
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            todayRoutine.title,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'Anybody',
            ),
          ),
          if (todayRoutine.type == 'cardio') ...[
            const SizedBox(height: 6),
            if (todayRoutine.planTitle != null &&
                todayRoutine.planWeekIndex != null)
              Text(
                '${todayRoutine.planTitle} • Semana ${todayRoutine.planWeekIndex! + 1}',
                style: const TextStyle(
                  color: AppColors.primaryContainer,
                  fontSize: 13,
                  fontFamily: 'JetBrains Mono',
                  fontWeight: FontWeight.bold,
                ),
              )
            else if (todayRoutine.targetKm != null &&
                todayRoutine.targetKm! > 0)
              Text(
                'Meta: ${todayRoutine.targetKm} KM',
                style: const TextStyle(
                  color: AppColors.primaryContainer,
                  fontSize: 13,
                  fontFamily: 'JetBrains Mono',
                  fontWeight: FontWeight.bold,
                ),
              )
            else if (todayRoutine.targetMinutes != null)
              Text(
                'Meta: ${todayRoutine.targetMinutes} minutos',
                style: const TextStyle(
                  color: AppColors.primaryContainer,
                  fontSize: 13,
                  fontFamily: 'JetBrains Mono',
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
          if (todayRoutine.notes != null && todayRoutine.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              todayRoutine.notes!,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              if (isActionable) ...[
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryContainer,
                      foregroundColor: AppColors.onPrimaryFixed,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      _startRoutineWorkout(context, todayRoutine);
                    },
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text(
                      'INICIAR',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.outlineVariant),
                    foregroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () {
                    context
                        .findAncestorStateOfType<MainNavigationState>()
                        ?.setIndex(1);
                  },
                  icon: const Icon(Icons.calendar_month, size: 16),
                  label: const Text(
                    'ROTINA SEMANAL',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getTodayRoutineColor(String type, String? cardioType) {
    if (type == 'rest') {
      return AppColors.onSurfaceVariant.withValues(alpha: 0.6);
    }
    if (type == 'gym') return AppColors.primaryContainer;
    if (type == 'custom') return const Color(0xFFFFD600);

    switch (cardioType) {
      case 'run':
        return const Color(0xFF00E5FF);
      case 'walk':
        return const Color(0xFF00E676);
      case 'bike':
        return const Color(0xFFFF9100);
      case 'jumprope':
        return const Color(0xFFD500F9);
      case 'plank':
        return const Color(0xFFFF1744);
      case 'pushup':
        return const Color(0xFF2979FF);
      default:
        return AppColors.primaryContainer;
    }
  }

  IconData _getTodayRoutineIcon(String type, String? cardioType) {
    if (type == 'rest') return Icons.hotel;
    if (type == 'gym') return Icons.fitness_center;
    if (type == 'custom') return Icons.dashboard_customize;

    switch (cardioType) {
      case 'run':
        return Icons.directions_run;
      case 'walk':
        return Icons.directions_walk;
      case 'bike':
        return Icons.directions_bike;
      case 'jumprope':
        return Icons.bolt;
      case 'plank':
        return Icons.hourglass_empty;
      case 'pushup':
        return Icons.accessibility_new;
      default:
        return Icons.speed;
    }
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
