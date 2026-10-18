import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../repositories/custom_plan_repository.dart';
import '../../repositories/workout_repository.dart';
import '../../repositories/goal_repository.dart';
import 'widgets/training_plan_card.dart';
import 'create_plan_screen.dart';
import '../../models/workout_interval.dart';
import '../../models/training_plan.dart';
import '../../models/activity_modality.dart';
import '../corrida_ativa/corrida_ativa_screen.dart';
import '../corrida_ativa/widgets/quick_activity_selector.dart';
import 'details/data_5km.dart';
import 'details/data_run_5km.dart';
import 'details/data_bike.dart';
import 'details/data_jump_rope.dart';
import 'details/data_plank.dart';

class PlanosDeTreinoScreen extends StatefulWidget {
  const PlanosDeTreinoScreen({super.key});

  @override
  State<PlanosDeTreinoScreen> createState() => _PlanosDeTreinoScreenState();
}

class _PlanosDeTreinoScreenState extends State<PlanosDeTreinoScreen> {
  int _activeTab =
      0; // 0 for Iniciar Atividade, 1 for Planos de Cardio, 2 for Desafios
  ActivityModality? _selectedModalityFilter;
  String? _selectedPlanTitle;

  // Quick Setup Cardio Variables (unified from RunSetupScreen)
  double _quickValue = 30.0;
  bool _quickIsDistanceMode = false;
  ActivityModality _quickModality = ActivityModality.run;

  final Map<String, bool> _collapsedSections = {
    'plan_corrida': false,
    'plan_ergometrica': false,
    'plan_pular_corda': false,
    'plan_prancha': false,
    'my_corrida': false,
    'my_caminhada': false,
    'my_ergometrica': false,
    'my_pular_corda': false,
    'my_prancha': false,
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await GoalRepository().loadGoal();
    _selectedPlanTitle = GoalRepository().selectedPlanTitle;
    await CustomPlanRepository().loadCustomWorkouts();
    await WorkoutRepository().loadWorkouts();
    setState(() {});
  }

  Future<void> _loadCustomPlans() async {
    await GoalRepository().loadGoal();
    _selectedPlanTitle = GoalRepository().selectedPlanTitle;
    await CustomPlanRepository().loadCustomWorkouts();
    await WorkoutRepository().loadWorkouts();
    setState(() {});
  }

  Future<void> _toggleFollowPlan(String planTitle) async {
    if (_selectedPlanTitle == planTitle) {
      await GoalRepository().setSelectedPlan(null);
      _selectedPlanTitle = null;
    } else {
      await GoalRepository().setSelectedPlan(planTitle);
      _selectedPlanTitle = planTitle;
    }
    setState(() {});
  }

  int _calculateTotalSeconds(List<WorkoutInterval> intervals) {
    return intervals.fold(
      0,
      (sum, interval) => sum + interval.plannedDurationSeconds,
    );
  }

  Widget _buildTimelineItem(
    int index,
    int total,
    WorkoutInterval interval,
    ActivityModality modality,
  ) {
    final isFirst = index == 0;
    final isLast = index == total - 1;
    final isJumpRope = modality == ActivityModality.jumpRope;
    final isPlank = modality == ActivityModality.plank;
    final int stretchTime = isPlank ? 60 : (isJumpRope ? 120 : 300);

    final isWarmup =
        isFirst &&
        interval.type == ActivityType.walk &&
        interval.durationSeconds == stretchTime;
    final isCooldown =
        isLast &&
        interval.type == ActivityType.walk &&
        interval.durationSeconds == stretchTime;
    final isRun = interval.type == ActivityType.run;

    final String label;
    final Color dotColor;
    if (isWarmup) {
      label = 'Aquecimento';
      dotColor = Colors.blueAccent;
    } else if (isCooldown) {
      label = 'Desaquecimento';
      dotColor = Colors.blueAccent;
    } else {
      if (modality == ActivityModality.stationaryBike) {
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
      } else {
        label = isRun ? 'Corrida' : 'Caminhada / Trote';
        dotColor = isRun
            ? const Color(0xFFFC5200)
            : AppColors.onSurfaceVariant.withValues(alpha: 0.5);
      }
    }

    final String baseValue = interval.durationSeconds != null
        ? '${(interval.durationSeconds! ~/ 60)}:${(interval.durationSeconds! % 60).toString().padLeft(2, '0')} min'
        : '${interval.distanceKm!.toStringAsFixed(2)} km';
    final targetParts = <String>[];
    if (interval.targetSpeedKph != null) {
      targetParts.add('${interval.targetSpeedKph!.toStringAsFixed(1)} km/h');
    }
    if (interval.targetInclinePercent != null) {
      targetParts.add(
        '${interval.targetInclinePercent!.toStringAsFixed(1)}% incl.',
      );
    }
    final valStr = targetParts.isEmpty
        ? baseValue
        : '$baseValue\n${targetParts.join(' • ')}';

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
                  child: Text(
                    valStr,
                    textAlign: TextAlign.right,
                    softWrap: true,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontFamily: 'JetBrains Mono',
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _confirmDeleteWorkout(BuildContext context, int index, String title) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Excluir Treino',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
        ),
        content: Text(
          'Tem certeza que deseja excluir o treino "$title"?',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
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
              await CustomPlanRepository().removeCustomWorkout(index);
              _loadCustomPlans();
            },
            child: const Text(
              'EXCLUIR',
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

  Widget _buildCustomWorkoutCard(
    BuildContext context,
    int index,
    WorkoutSession workout,
  ) {
    final totalTime = workout.intervals.fold(
      0,
      (sum, i) => sum + i.plannedDurationSeconds,
    );
    final totalDistance = workout.intervals.fold(
      0.0,
      (sum, i) => sum + (i.distanceKm ?? 0.0),
    );

    final minutes = totalTime ~/ 60;
    final remainingSeconds = totalTime % 60;
    final timeString = remainingSeconds > 0
        ? '${minutes}m ${remainingSeconds}s'
        : '${minutes}m';

    final runIntervals = workout.intervals
        .where((i) => i.type == ActivityType.run)
        .length;
    final walkIntervals = workout.intervals
        .where((i) => i.type == ActivityType.walk)
        .length;

    String detailsString = '';
    if (totalDistance > 0) {
      detailsString = '${totalDistance.toStringAsFixed(2)} km • ';
    } else {
      detailsString = '$timeString • ';
    }
    detailsString +=
        '${workout.intervals.length} int (${runIntervals}C / ${walkIntervals}A)';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: InkWell(
        onTap: () {
          showDialog(
            context: context,
            builder: (context) {
              StretchingOption selectedOption = StretchingOption.both;
              return StatefulBuilder(
                builder: (context, setDialogState) {
                  final adjustedIntervals = _setupIntervalsForOption(
                    workout.intervals,
                    selectedOption,
                    workout.modality,
                  );
                  final totalMin =
                      (_calculateTotalSeconds(adjustedIntervals) / 60)
                          .toStringAsFixed(0);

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
                                  workout.title.toUpperCase(),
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
                                workout.modality ==
                                        ActivityModality.stationaryBike
                                    ? Icons.directions_bike
                                    : (workout.modality == ActivityModality.walk
                                          ? Icons.directions_walk
                                          : (workout.modality ==
                                                    ActivityModality.jumpRope
                                                ? Icons.bolt
                                                : (workout.modality ==
                                                          ActivityModality.plank
                                                      ? Icons.shield
                                                      : Icons.directions_run))),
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
                                      '$totalMin min',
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
                                      '${adjustedIntervals.length}',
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
                              _buildStretchingSegment(
                                context,
                                setDialogState,
                                'Ambos',
                                StretchingOption.both,
                                selectedOption,
                                () {
                                  setDialogState(
                                    () =>
                                        selectedOption = StretchingOption.both,
                                  );
                                },
                              ),
                              _buildStretchingSegment(
                                context,
                                setDialogState,
                                'Inicial',
                                StretchingOption.onlyInitial,
                                selectedOption,
                                () {
                                  setDialogState(
                                    () => selectedOption =
                                        StretchingOption.onlyInitial,
                                  );
                                },
                              ),
                              _buildStretchingSegment(
                                context,
                                setDialogState,
                                'Final',
                                StretchingOption.onlyFinal,
                                selectedOption,
                                () {
                                  setDialogState(
                                    () => selectedOption =
                                        StretchingOption.onlyFinal,
                                  );
                                },
                              ),
                              _buildStretchingSegment(
                                context,
                                setDialogState,
                                'Nenhum',
                                StretchingOption.none,
                                selectedOption,
                                () {
                                  setDialogState(
                                    () =>
                                        selectedOption = StretchingOption.none,
                                  );
                                },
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
                                children: adjustedIntervals.asMap().entries.map(
                                  (entry) {
                                    return _buildTimelineItem(
                                      entry.key,
                                      adjustedIntervals.length,
                                      entry.value,
                                      workout.modality,
                                    );
                                  },
                                ).toList(),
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
                                    side: const BorderSide(
                                      color: AppColors.outlineVariant,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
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
                                  onPressed: () async {
                                    Navigator.pop(context);
                                    await Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            CorridaAtivaScreen(
                                              title: workout.title,
                                              intervals: adjustedIntervals,
                                              modality: workout.modality,
                                              askStretching: false,
                                            ),
                                      ),
                                    );
                                    _loadCustomPlans();
                                  },
                                  icon: const Icon(Icons.play_arrow, size: 20),
                                  label: const Text(
                                    'INICIAR',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryContainer,
                                    foregroundColor: AppColors.onPrimaryFixed,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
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
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  workout.modality == ActivityModality.stationaryBike
                      ? Icons.directions_bike
                      : (workout.modality == ActivityModality.walk
                            ? Icons.directions_walk
                            : (workout.modality == ActivityModality.jumpRope
                                  ? Icons.bolt
                                  : (workout.modality == ActivityModality.plank
                                        ? Icons.shield
                                        : Icons.directions_run))),
                  color: AppColors.primaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      workout.title.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Anybody',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detailsString,
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AppColors.primaryContainer,
                  size: 22,
                ),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => CreatePlanScreen(
                        workoutToEdit: workout,
                        editIndex: index,
                      ),
                    ),
                  );
                  _loadCustomPlans();
                },
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                  size: 22,
                ),
                onPressed: () =>
                    _confirmDeleteWorkout(context, index, workout.title),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: AppColors.onPrimaryFixed,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildTabButton(0, 'INICIAR ATIVIDADE'),
          const SizedBox(width: 8),
          _buildTabButton(1, 'PLANOS DE CARDIO'),
          const SizedBox(width: 8),
          _buildTabButton(2, 'DESAFIOS DO MÊS'),
        ],
      ),
    );
  }

  Widget _buildTabButton(int index, String title) {
    final isActive = _activeTab == index;
    return GestureDetector(
      onTap: () => setState(() {
        _activeTab = index;
        _selectedModalityFilter = null; // Clear filter when changing tab
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryContainer
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isActive
                ? AppColors.primaryContainer
                : AppColors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isActive
                ? AppColors.onPrimaryFixed
                : AppColors.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            fontSize: 12,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildChallengesView() {
    final now = DateTime.now();
    final currentMonthName = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ][now.month - 1];

    final workouts = WorkoutRepository().workouts;
    final monthWorkouts = workouts
        .where((w) => w.date.month == now.month && w.date.year == now.year)
        .toList();

    // 10K Challenge
    final maxSingleRun = monthWorkouts.isEmpty
        ? 0.0
        : monthWorkouts
              .map((w) => w.distance ?? 0.0)
              .reduce((a, b) => a > b ? a : b);
    final challenge10kCompleted = maxSingleRun >= 10.0;

    // Consistency Challenge
    final runCount = monthWorkouts.length;
    final challengeConsistencyCompleted = runCount >= 3;

    // Volume Challenge
    final totalMonthlyVolume = monthWorkouts.fold(
      0.0,
      (sum, w) => sum + (w.distance ?? 0.0),
    );
    final challengeVolumeCompleted = totalMonthlyVolume >= 50.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DESAFIOS DE $currentMonthName'.toUpperCase(),
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            fontFamily: 'Anybody',
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Participe dos desafios mensais oficiais e conquiste medalhas virtuais exclusivas para seu perfil.',
          style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 24),

        _buildChallengeCard(
          title: 'Desafio 10K do Mês',
          description:
              'Complete uma corrida individual de no mínimo 10 quilômetros.',
          targetText: '${maxSingleRun.toStringAsFixed(1)} / 10.0 km',
          progress: (maxSingleRun / 10.0).clamp(0.0, 1.0),
          isCompleted: challenge10kCompleted,
          icon: Icons.emoji_events_outlined,
          badgeColor: const Color(0xFFFC5200), // Strava Orange
        ),
        const SizedBox(height: 16),
        _buildChallengeCard(
          title: 'Mestre da Consistência',
          description: 'Registre pelo menos 3 sessões de corrida neste mês.',
          targetText: '$runCount / 3 treinos',
          progress: (runCount / 3.0).clamp(0.0, 1.0),
          isCompleted: challengeConsistencyCompleted,
          icon: Icons.calendar_today_outlined,
          badgeColor: AppColors.primaryContainer, // Volt
        ),
        const SizedBox(height: 16),
        _buildChallengeCard(
          title: 'Volume Mensal 50K',
          description:
              'Acumule um total de 50 quilômetros rodados ao longo do mês.',
          targetText: '${totalMonthlyVolume.toStringAsFixed(1)} / 50.0 km',
          progress: (totalMonthlyVolume / 50.0).clamp(0.0, 1.0),
          isCompleted: challengeVolumeCompleted,
          icon: Icons.running_with_errors_outlined,
          badgeColor: const Color(0xFF00C3F4), // Cyan
        ),
      ],
    );
  }

  Widget _buildChallengeCard({
    required String title,
    required String description,
    required String targetText,
    required double progress,
    required bool isCompleted,
    required IconData icon,
    required Color badgeColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted
              ? badgeColor.withValues(alpha: 0.4)
              : AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Badge
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCompleted
                  ? badgeColor.withValues(alpha: 0.15)
                  : AppColors.surfaceContainerHigh,
              shape: BoxShape.circle,
              border: Border.all(
                color: isCompleted
                    ? badgeColor
                    : AppColors.outlineVariant.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: Icon(
              icon,
              color: isCompleted ? badgeColor : AppColors.onSurfaceVariant,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          // Info and Progress
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Anybody',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isCompleted
                              ? AppColors.primary
                              : AppColors.onSurface,
                        ),
                      ),
                    ),
                    if (isCompleted)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'COMPLETO',
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      targetText,
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      '${(progress * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isCompleted
                            ? badgeColor
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: AppColors.outlineVariant.withValues(
                      alpha: 0.2,
                    ),
                    color: isCompleted
                        ? badgeColor
                        : AppColors.primaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModalityFilterBar() {
    final List<_ModalityFilterItem> filters = [
      _ModalityFilterItem(
        label: 'Todos',
        modality: null,
        icon: Icons.grid_view_rounded,
      ),
      _ModalityFilterItem(
        label: 'Corrida',
        modality: ActivityModality.run,
        icon: Icons.directions_run,
      ),
      _ModalityFilterItem(
        label: 'Esteira',
        modality: ActivityModality.treadmill,
        icon: Icons.speed,
      ),
      _ModalityFilterItem(
        label: 'Caminhada',
        modality: ActivityModality.walk,
        icon: Icons.directions_walk,
      ),
      _ModalityFilterItem(
        label: 'Ergométrica',
        modality: ActivityModality.stationaryBike,
        icon: Icons.directions_bike,
      ),
      _ModalityFilterItem(
        label: 'Pular Corda',
        modality: ActivityModality.jumpRope,
        icon: Icons.bolt,
      ),
      _ModalityFilterItem(
        label: 'Prancha',
        modality: ActivityModality.plank,
        icon: Icons.shield,
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((item) {
          final isSelected = _selectedModalityFilter == item.modality;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              showCheckmark: false,
              avatar: Icon(
                item.icon,
                size: 16,
                color: isSelected
                    ? AppColors.onPrimaryFixed
                    : AppColors.onSurfaceVariant,
              ),
              label: Text(item.label),
              labelStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? AppColors.onPrimaryFixed
                    : AppColors.onSurfaceVariant,
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedModalityFilter = item.modality;
                });
              },
              backgroundColor: AppColors.surfaceContainer,
              selectedColor: AppColors.primaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected
                      ? AppColors.primaryContainer
                      : AppColors.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    IconData icon,
    bool isCollapsed,
    VoidCallback onToggle,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 12),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primaryContainer, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    letterSpacing: 1.0,
                    fontFamily: 'Anybody',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                isCollapsed
                    ? Icons.keyboard_arrow_down
                    : Icons.keyboard_arrow_up,
                color: AppColors.onSurfaceVariant,
                size: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Divider(
                  color: AppColors.outlineVariant.withValues(alpha: 0.2),
                  thickness: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickSetupView() {
    final isBike = _quickModality == ActivityModality.stationaryBike;
    final isTreadmill = _quickModality == ActivityModality.treadmill;
    String btnText = 'INICIAR CORRIDA';
    IconData headerIcon = Icons.directions_run;

    if (_quickModality == ActivityModality.walk) {
      btnText = 'INICIAR CAMINHADA';
      headerIcon = Icons.directions_walk;
    } else if (_quickModality == ActivityModality.stationaryBike) {
      btnText = 'INICIAR PEDALADA';
      headerIcon = Icons.directions_bike;
    } else if (isTreadmill) {
      btnText = 'INICIAR ESTEIRA';
      headerIcon = Icons.speed;
    } else if (_quickModality == ActivityModality.jumpRope) {
      btnText = 'INICIAR PULAR CORDA';
      headerIcon = Icons.bolt;
    } else if (_quickModality == ActivityModality.plank) {
      btnText = 'INICIAR PRANCHA';
      headerIcon = Icons.hourglass_bottom;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'INICIAR ATIVIDADE',
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w800,
            fontFamily: 'Anybody',
            color: AppColors.primary,
          ),
        ),
        const Text(
          'Configure uma atividade rápida baseada em tempo ou distância e inicie imediatamente.',
          style: TextStyle(fontSize: 18, color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 32),

        // Full-width selector centers its three shortcuts even on narrow phones.
        QuickActivitySelector(
          selected: _quickModality,
          onSelected: (modality) => setState(() {
            _quickModality = modality;
            if (quickActivityUsesTimeOnly(modality)) {
              _quickIsDistanceMode = false;
              _quickValue = 30;
            }
          }),
        ),
        const SizedBox(height: 48),

        Center(
          child: Column(
            children: [
              Icon(headerIcon, size: 80, color: AppColors.onSurfaceVariant),
              const SizedBox(height: 24),
              Text(
                '${_quickValue.toInt()} ${_quickIsDistanceMode ? 'KM' : 'MIN'}',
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
        const SizedBox(height: 24),

        if (quickActivityUsesTimeOnly(_quickModality))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.15),
              ),
            ),
            child: Text(
              isTreadmill
                  ? 'Treino indoor por tempo, sem GPS. Ao finalizar, informe a distância exibida na esteira.'
                  : isBike
                  ? 'Ciclismo indoor por tempo. Informe a distância manualmente ao concluir.'
                  : 'Atividade indoor por tempo, sem necessidade de GPS.',
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          )
        else
          SwitchListTile(
            title: Text(
              _quickIsDistanceMode ? 'Modo Distância' : 'Modo Tempo',
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
            value: _quickIsDistanceMode,
            activeThumbColor: AppColors.primaryContainer,
            onChanged: (value) {
              setState(() {
                _quickIsDistanceMode = value;
                _quickValue = value ? 5.0 : 30.0;
              });
            },
          ),
        const SizedBox(height: 16),
        Slider(
          value: _quickValue,
          min: _quickIsDistanceMode ? 1 : 5,
          max: _quickIsDistanceMode ? 42 : 120,
          divisions: _quickIsDistanceMode ? 41 : 23,
          activeColor: AppColors.primaryContainer,
          inactiveColor: AppColors.surfaceContainerHigh,
          onChanged: (value) {
            setState(() {
              _quickValue = value;
            });
          },
        ),

        const SizedBox(height: 48),
        ElevatedButton(
          onPressed: () async {
            final navigatorContext = context;
            String workoutTitle = 'Corrida Livre';
            if (_quickModality == ActivityModality.walk) {
              workoutTitle = 'Caminhada Livre';
            } else if (_quickModality == ActivityModality.stationaryBike) {
              workoutTitle = 'Bicicleta Ergométrica';
            } else if (_quickModality == ActivityModality.treadmill) {
              workoutTitle = 'Esteira Livre';
            } else if (_quickModality == ActivityModality.jumpRope) {
              workoutTitle = 'Pular Corda Livre';
            } else if (_quickModality == ActivityModality.plank) {
              workoutTitle = 'Prancha Livre';
            }

            final intervals = [
              _quickIsDistanceMode
                  ? WorkoutInterval(
                      type: ActivityType.run,
                      distanceKm: _quickValue,
                    )
                  : WorkoutInterval(
                      type: _quickModality != ActivityModality.walk
                          ? ActivityType.run
                          : ActivityType.walk,
                      durationSeconds: (_quickValue * 60).toInt(),
                    ),
            ];
            final stretched = await CorridaAtivaScreen.showPreWorkoutDialog(
              navigatorContext,
              workoutTitle,
              intervals,
              _quickModality,
            );
            if (stretched == null || !navigatorContext.mounted) return;
            Navigator.of(navigatorContext).push(
              MaterialPageRoute(
                builder: (context) => CorridaAtivaScreen(
                  title: workoutTitle,
                  modality: _quickModality,
                  intervals: stretched,
                  askStretching: false,
                ),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryContainer,
            foregroundColor: AppColors.onPrimaryFixed,
            minimumSize: const Size(double.infinity, 64),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            btnText,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final customPlans = CustomPlanRepository().customWorkouts;
    final runPlans = customPlans
        .asMap()
        .entries
        .where((e) => e.value.modality == ActivityModality.run)
        .toList();
    final walkPlans = customPlans
        .asMap()
        .entries
        .where((e) => e.value.modality == ActivityModality.walk)
        .toList();
    final treadmillPlans = customPlans
        .asMap()
        .entries
        .where((e) => e.value.modality == ActivityModality.treadmill)
        .toList();
    final bikePlans = customPlans
        .asMap()
        .entries
        .where((e) => e.value.modality == ActivityModality.stationaryBike)
        .toList();
    final jumpRopePlans = customPlans
        .asMap()
        .entries
        .where((e) => e.value.modality == ActivityModality.jumpRope)
        .toList();
    final plankPlans = customPlans
        .asMap()
        .entries
        .where((e) => e.value.modality == ActivityModality.plank)
        .toList();

    final isAerobics = _activeTab == 1;

    final showRun =
        isAerobics &&
        (_selectedModalityFilter == null ||
            _selectedModalityFilter == ActivityModality.run);
    final showWalk =
        isAerobics &&
        (_selectedModalityFilter == null ||
            _selectedModalityFilter == ActivityModality.walk);
    final showTreadmill =
        isAerobics &&
        (_selectedModalityFilter == null ||
            _selectedModalityFilter == ActivityModality.treadmill);
    final showBike =
        isAerobics &&
        (_selectedModalityFilter == null ||
            _selectedModalityFilter == ActivityModality.stationaryBike);
    final showJumpRope =
        isAerobics &&
        (_selectedModalityFilter == null ||
            _selectedModalityFilter == ActivityModality.jumpRope);
    final showPlank =
        isAerobics &&
        (_selectedModalityFilter == null ||
            _selectedModalityFilter == ActivityModality.plank);

    final hasFilteredCustom =
        (showRun && runPlans.isNotEmpty) ||
        (showWalk && walkPlans.isNotEmpty) ||
        (showTreadmill && treadmillPlans.isNotEmpty) ||
        (showBike && bikePlans.isNotEmpty) ||
        (showJumpRope && jumpRopePlans.isNotEmpty) ||
        (showPlank && plankPlans.isNotEmpty);

    final hasAnyCustomForTab =
        runPlans.isNotEmpty ||
        walkPlans.isNotEmpty ||
        treadmillPlans.isNotEmpty ||
        bikePlans.isNotEmpty ||
        jumpRopePlans.isNotEmpty ||
        plankPlans.isNotEmpty;

    final String emptyCustomText;
    if (_selectedModalityFilter == null) {
      emptyCustomText =
          'Nenhum treino cardio/aeróbico personalizado encontrado.';
    } else {
      final modalityName = _selectedModalityFilter == ActivityModality.run
          ? "Corrida"
          : _selectedModalityFilter == ActivityModality.walk
          ? "Caminhada"
          : _selectedModalityFilter == ActivityModality.treadmill
          ? "Esteira"
          : _selectedModalityFilter == ActivityModality.stationaryBike
          ? "Bicicleta"
          : _selectedModalityFilter == ActivityModality.jumpRope
          ? "Pular Corda"
          : "Prancha";
      emptyCustomText = 'Nenhum treino de $modalityName encontrado.';
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.surfaceContainer,
            ),
            SizedBox(width: 16),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'STRIDE_PRO',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                    color: AppColors.primaryContainer,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.notifications), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTabBar(),
            const SizedBox(height: 24),
            if (_activeTab == 1) ...[
              _buildModalityFilterBar(),
              const SizedBox(height: 24),
            ] else
              const SizedBox(height: 8),

            if (_activeTab == 0) ...[
              _buildQuickSetupView(),
            ] else if (_activeTab == 1) ...[
              const Text(
                'PLANOS DE CARDIO',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Anybody',
                  color: AppColors.primary,
                ),
              ),
              const Text(
                'Selecione seu próximo marco. Rotinas de alta intensidade projetadas para progressão cinética.',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),

              if (showRun) ...[
                _buildSectionHeader(
                  'Corrida',
                  Icons.directions_run,
                  _collapsedSections['plan_corrida'] ?? false,
                  () => setState(
                    () => _collapsedSections['plan_corrida'] =
                        !(_collapsedSections['plan_corrida'] ?? false),
                  ),
                ),
                if (!(_collapsedSections['plan_corrida'] ?? false))
                  TrainingPlanCard(
                    title: 'Fundação 5 km • Corrida',
                    level: 'INICIANTE → INTERMEDIÁRIO',
                    description:
                        'Oito semanas de corrida na rua ou pista: progressão de tempo e distância com GPS e três sessões diferentes a cada semana.',
                    duration: '8 SEM',
                    isActive: true,
                    plan: plan5kmCorrida,
                    isFollowed: _selectedPlanTitle == plan5kmCorrida.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(plan5kmCorrida.title),
                  ),
              ],

              if (showTreadmill) ...[
                _buildSectionHeader(
                  'Esteira',
                  Icons.speed,
                  _collapsedSections['plan_esteira'] ?? false,
                  () => setState(
                    () => _collapsedSections['plan_esteira'] =
                        !(_collapsedSections['plan_esteira'] ?? false),
                  ),
                ),
                if (!(_collapsedSections['plan_esteira'] ?? false))
                  TrainingPlanCard(
                    title: '5 km na Esteira',
                    level: 'INICIANTE → INTERMEDIÁRIO',
                    description:
                        'Plano progressivo de 8 semanas. O app informa velocidade em km/h, inclinação, próximo ajuste e permite confirmar a distância real mostrada no painel da esteira.',
                    duration: '8 SEM',
                    isActive: true,
                    plan: plan5km,
                    isFollowed: _selectedPlanTitle == plan5km.title,
                    onToggleFollow: () => _toggleFollowPlan(plan5km.title),
                  ),
              ],

              if (showBike) ...[
                _buildSectionHeader(
                  'Bicicleta Ergométrica',
                  Icons.directions_bike,
                  _collapsedSections['plan_ergometrica'] ?? false,
                  () => setState(
                    () => _collapsedSections['plan_ergometrica'] =
                        !(_collapsedSections['plan_ergometrica'] ?? false),
                  ),
                ),
                if (!(_collapsedSections['plan_ergometrica'] ?? false)) ...[
                  TrainingPlanCard(
                    title: 'Cardio HIIT Ergométrica',
                    level: 'INICIANTE',
                    description:
                        'Acelere seu metabolismo e queime calorias com sessões intervaladas de alta intensidade desenhadas especificamente para ciclismo indoor.',
                    duration: '4 SEM',
                    isActive: false,
                    plan: planBike,
                    isFollowed: _selectedPlanTitle == planBike.title,
                    onToggleFollow: () => _toggleFollowPlan(planBike.title),
                  ),
                  const SizedBox(height: 16),
                  TrainingPlanCard(
                    title: 'HIIT Intermediário Ergométrica',
                    level: 'INTERMEDIÁRIO',
                    description:
                        'Desafie seu limiar de lactato com intervalos de potência estendida e tempo de recuperação reduzido na bicicleta ergométrica.',
                    duration: '6 SEM',
                    isActive: false,
                    plan: planBikeIntermediate,
                    isFollowed:
                        _selectedPlanTitle == planBikeIntermediate.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(planBikeIntermediate.title),
                  ),
                  const SizedBox(height: 16),
                  TrainingPlanCard(
                    title: 'Power Endurance Ergométrica',
                    level: 'AVANÇADO',
                    description:
                        'Rotina implacável de potência e resistência extrema com intervalos longos e mínima recuperação para atletas avançados.',
                    duration: '8 SEM',
                    isActive: false,
                    plan: planBikeAdvanced,
                    isFollowed: _selectedPlanTitle == planBikeAdvanced.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(planBikeAdvanced.title),
                  ),
                ],
              ],

              if (showJumpRope) ...[
                if (showBike) const SizedBox(height: 16),
                _buildSectionHeader(
                  'Pular Corda',
                  Icons.bolt,
                  _collapsedSections['plan_pular_corda'] ?? false,
                  () => setState(
                    () => _collapsedSections['plan_pular_corda'] =
                        !(_collapsedSections['plan_pular_corda'] ?? false),
                  ),
                ),
                if (!(_collapsedSections['plan_pular_corda'] ?? false)) ...[
                  TrainingPlanCard(
                    title: 'Pular Corda Iniciante',
                    level: 'INICIANTE',
                    description:
                        'Construa sua coordenação, ritmo e resistência cardiovascular básica com este programa de 4 semanas. Perfeito para quem está começando.',
                    duration: '4 SEM',
                    isActive: false,
                    plan: planJumpRopeBeginner,
                    isFollowed:
                        _selectedPlanTitle == planJumpRopeBeginner.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(planJumpRopeBeginner.title),
                  ),
                  const SizedBox(height: 16),
                  TrainingPlanCard(
                    title: 'Pular Corda Intermediário',
                    level: 'INTERMEDIÁRIO',
                    description:
                        'Aumente a intensidade e o ritmo dos seus saltos com este programa de 6 semanas, reduzindo o tempo de descanso e adicionando variações de ritmo.',
                    duration: '6 SEM',
                    isActive: false,
                    plan: planJumpRopeIntermediate,
                    isFollowed:
                        _selectedPlanTitle == planJumpRopeIntermediate.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(planJumpRopeIntermediate.title),
                  ),
                  const SizedBox(height: 16),
                  TrainingPlanCard(
                    title: 'Pular Corda Avançado',
                    level: 'AVANÇADO',
                    description:
                        'Programa implacável de 8 semanas com foco em alta intensidade (HIIT), resistência extrema e velocidade para atletas experientes.',
                    duration: '8 SEM',
                    isActive: false,
                    plan: planJumpRopeAdvanced,
                    isFollowed:
                        _selectedPlanTitle == planJumpRopeAdvanced.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(planJumpRopeAdvanced.title),
                  ),
                ],
              ],

              if (showPlank) ...[
                if (showJumpRope || showBike || showRun || showWalk)
                  const SizedBox(height: 16),
                _buildSectionHeader(
                  'Prancha',
                  Icons.shield,
                  _collapsedSections['plan_prancha'] ?? false,
                  () => setState(
                    () => _collapsedSections['plan_prancha'] =
                        !(_collapsedSections['plan_prancha'] ?? false),
                  ),
                ),
                if (!(_collapsedSections['plan_prancha'] ?? false)) ...[
                  TrainingPlanCard(
                    title: 'Prancha Iniciante',
                    level: 'INICIANTE',
                    description:
                        'Fortaleça seu core com este programa de 4 semanas. Focado na base estrutural da prancha com intervalos acessíveis.',
                    duration: '4 SEM',
                    isActive: false,
                    plan: planPlankBeginner,
                    isFollowed: _selectedPlanTitle == planPlankBeginner.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(planPlankBeginner.title),
                  ),
                  const SizedBox(height: 16),
                  TrainingPlanCard(
                    title: 'Prancha Intermediário',
                    level: 'INTERMEDIÁRIO',
                    description:
                        'Desafie sua estabilidade abdominal com este programa de 6 semanas, aumentando o tempo de prancha e reduzindo a recuperação.',
                    duration: '6 SEM',
                    isActive: false,
                    plan: planPlankIntermediate,
                    isFollowed:
                        _selectedPlanTitle == planPlankIntermediate.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(planPlankIntermediate.title),
                  ),
                  const SizedBox(height: 16),
                  TrainingPlanCard(
                    title: 'Prancha Avançado',
                    level: 'AVANÇADO',
                    description:
                        'Programa implacável de 8 semanas para atletas. Tiros longos de prancha com tempo de recuperação extremamente curto.',
                    duration: '8 SEM',
                    isActive: false,
                    plan: planPlankAdvanced,
                    isFollowed: _selectedPlanTitle == planPlankAdvanced.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(planPlankAdvanced.title),
                  ),
                ],
              ],

              const SizedBox(height: 32),
              const Text(
                'MEUS TREINOS',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontFamily: 'Anybody',
                ),
              ),
              const SizedBox(height: 16),

              if (!hasAnyCustomForTab)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 32,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.outlineVariant.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.directions_run,
                        color: AppColors.outlineVariant,
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Nenhum treino de Cardio personalizado',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Anybody',
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Toque no "+" abaixo para criar seu primeiro treino!',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else if (!hasFilteredCustom)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      emptyCustomText,
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 14,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                )
              else ...[
                if (showTreadmill && treadmillPlans.isNotEmpty) ...[
                  _buildSectionHeader(
                    'Esteira',
                    Icons.speed,
                    _collapsedSections['my_esteira'] ?? false,
                    () => setState(
                      () => _collapsedSections['my_esteira'] =
                          !(_collapsedSections['my_esteira'] ?? false),
                    ),
                  ),
                  if (!(_collapsedSections['my_esteira'] ?? false)) ...[
                    ...treadmillPlans.map(
                      (entry) => _buildCustomWorkoutCard(
                        context,
                        entry.key,
                        entry.value,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
                if (showRun && runPlans.isNotEmpty) ...[
                  _buildSectionHeader(
                    'Corrida',
                    Icons.directions_run,
                    _collapsedSections['my_corrida'] ?? false,
                    () => setState(
                      () => _collapsedSections['my_corrida'] =
                          !(_collapsedSections['my_corrida'] ?? false),
                    ),
                  ),
                  if (!(_collapsedSections['my_corrida'] ?? false)) ...[
                    ...runPlans.map(
                      (entry) => _buildCustomWorkoutCard(
                        context,
                        entry.key,
                        entry.value,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
                if (showWalk && walkPlans.isNotEmpty) ...[
                  _buildSectionHeader(
                    'Caminhada',
                    Icons.directions_walk,
                    _collapsedSections['my_caminhada'] ?? false,
                    () => setState(
                      () => _collapsedSections['my_caminhada'] =
                          !(_collapsedSections['my_caminhada'] ?? false),
                    ),
                  ),
                  if (!(_collapsedSections['my_caminhada'] ?? false)) ...[
                    ...walkPlans.map(
                      (entry) => _buildCustomWorkoutCard(
                        context,
                        entry.key,
                        entry.value,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
                if (showBike && bikePlans.isNotEmpty) ...[
                  _buildSectionHeader(
                    'Bicicleta Ergométrica',
                    Icons.directions_bike,
                    _collapsedSections['my_ergometrica'] ?? false,
                    () => setState(
                      () => _collapsedSections['my_ergometrica'] =
                          !(_collapsedSections['my_ergometrica'] ?? false),
                    ),
                  ),
                  if (!(_collapsedSections['my_ergometrica'] ?? false)) ...[
                    ...bikePlans.map(
                      (entry) => _buildCustomWorkoutCard(
                        context,
                        entry.key,
                        entry.value,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
                if (showJumpRope && jumpRopePlans.isNotEmpty) ...[
                  _buildSectionHeader(
                    'Pular Corda',
                    Icons.bolt,
                    _collapsedSections['my_pular_corda'] ?? false,
                    () => setState(
                      () => _collapsedSections['my_pular_corda'] =
                          !(_collapsedSections['my_pular_corda'] ?? false),
                    ),
                  ),
                  if (!(_collapsedSections['my_pular_corda'] ?? false)) ...[
                    ...jumpRopePlans.map(
                      (entry) => _buildCustomWorkoutCard(
                        context,
                        entry.key,
                        entry.value,
                      ),
                    ),
                  ],
                ],
                if (showPlank && plankPlans.isNotEmpty) ...[
                  _buildSectionHeader(
                    'Prancha',
                    Icons.shield,
                    _collapsedSections['my_prancha'] ?? false,
                    () => setState(
                      () => _collapsedSections['my_prancha'] =
                          !(_collapsedSections['my_prancha'] ?? false),
                    ),
                  ),
                  if (!(_collapsedSections['my_prancha'] ?? false)) ...[
                    ...plankPlans.map(
                      (entry) => _buildCustomWorkoutCard(
                        context,
                        entry.key,
                        entry.value,
                      ),
                    ),
                  ],
                ],
              ],
            ] else
              _buildChallengesView(),
          ],
        ),
      ),
      floatingActionButton: _activeTab == 1
          ? FloatingActionButton(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const CreatePlanScreen(),
                  ),
                );
                _loadCustomPlans();
              },
              backgroundColor: AppColors.primaryContainer,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  bool _hasInitialStretching(List<WorkoutInterval> intervals) {
    if (intervals.isEmpty) return false;
    final first = intervals.first;
    return first.type == ActivityType.walk &&
        (first.durationSeconds == 300 ||
            first.durationSeconds == 60 ||
            first.durationSeconds == 120);
  }

  bool _hasFinalStretching(List<WorkoutInterval> intervals) {
    if (intervals.length < 2) return false;
    final last = intervals.last;
    return last.type == ActivityType.walk &&
        (last.durationSeconds == 300 ||
            last.durationSeconds == 60 ||
            last.durationSeconds == 120);
  }

  List<WorkoutInterval> _setupIntervalsForOption(
    List<WorkoutInterval> originalIntervals,
    StretchingOption option,
    ActivityModality modality,
  ) {
    List<WorkoutInterval> list = List.from(originalIntervals);
    final bool hasInitial = _hasInitialStretching(list);
    final bool hasFinal = _hasFinalStretching(list);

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
        : (modality == ActivityModality.jumpRope ? 120 : 300);
    final bool nowHasInitial = _hasInitialStretching(list);
    final bool nowHasFinal = _hasFinalStretching(list);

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

  Widget _buildStretchingSegment(
    BuildContext context,
    StateSetter setDialogState,
    String label,
    StretchingOption option,
    StretchingOption selectedOption,
    VoidCallback onTap,
  ) {
    final isSelected = option == selectedOption;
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
}

class _ModalityFilterItem {
  final String label;
  final ActivityModality? modality;
  final IconData icon;

  _ModalityFilterItem({required this.label, this.modality, required this.icon});
}
