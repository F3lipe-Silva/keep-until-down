import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../repositories/custom_plan_repository.dart';
import '../../repositories/workout_repository.dart';
import '../../repositories/goal_repository.dart';
import 'widgets/activity_setup_sheet.dart';
import 'widgets/training_plan_card.dart';
import 'create_plan_screen.dart';
import '../../models/workout_interval.dart';
import '../../models/training_plan.dart';
import '../../models/activity_modality.dart';
import '../../widgets/profile_avatar_button.dart';
import '../../widgets/value_input_dialog.dart';
import '../corrida_ativa/corrida_ativa_screen.dart';
import '../corrida_ativa/widgets/quick_activity_selector.dart';
import '../corrida_ativa/widgets/stretching_editor.dart';
import 'details/data_5km.dart';
import 'details/data_run_5km.dart';
import 'details/data_taf_treadmill.dart';

class PlanosDeTreinoScreen extends StatefulWidget {
  const PlanosDeTreinoScreen({super.key});

  @override
  State<PlanosDeTreinoScreen> createState() => _PlanosDeTreinoScreenState();
}

class _PlanosDeTreinoScreenState extends State<PlanosDeTreinoScreen> {
  int _activeTab =
      0; // 0 for Iniciar Atividade, 1 for Planos de Cardio, 2 for Todos os Exercícios, 3 for Desafios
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
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _loadCustomPlans() async {
    await GoalRepository().loadGoal();
    _selectedPlanTitle = GoalRepository().selectedPlanTitle;
    await CustomPlanRepository().loadCustomWorkouts();
    await WorkoutRepository().loadWorkouts();
    if (!mounted) return;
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
    ActivityModality modality, {
    int? initialStretchSeconds,
    int? finalStretchSeconds,
  }) {
    final isFirst = index == 0;
    final isLast = index == total - 1;
    final isJumpRope = modality == ActivityModality.jumpRope;
    final fallbackStretch = defaultStretchSecondsFor(modality);
    final warmupSeconds = initialStretchSeconds ?? fallbackStretch;
    final cooldownSeconds = finalStretchSeconds ?? fallbackStretch;

    final isWarmup =
        isFirst &&
        interval.type == ActivityType.walk &&
        interval.durationSeconds == warmupSeconds;
    final isCooldown =
        isLast &&
        interval.type == ActivityType.walk &&
        interval.durationSeconds == cooldownSeconds;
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
              final defaultStretchMinutes =
                  (defaultStretchSecondsFor(workout.modality) / 60)
                      .round()
                      .clamp(1, 60);
              final detectedInitial = hasInitialStretching(workout.intervals)
                  ? workout.intervals.first.durationSeconds
                  : null;
              final detectedFinal = hasFinalStretching(workout.intervals)
                  ? workout.intervals.last.durationSeconds
                  : null;
              var selectedOption = StretchingOption.both;
              var initialMinutes = detectedInitial != null
                  ? (detectedInitial / 60).round().clamp(1, 60)
                  : defaultStretchMinutes;
              var finalMinutes = detectedFinal != null
                  ? (detectedFinal / 60).round().clamp(1, 60)
                  : defaultStretchMinutes;
              return StatefulBuilder(
                builder: (context, setDialogState) {
                  final adjustedIntervals = applyStretchingOption(
                    workout.intervals,
                    selectedOption,
                    workout.modality,
                    initialStretchSeconds: initialMinutes * 60,
                    finalStretchSeconds: finalMinutes * 60,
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
                          StretchingEditor(
                            option: selectedOption,
                            initialMinutes: initialMinutes,
                            finalMinutes: finalMinutes,
                            onOptionChanged: (option) =>
                                setDialogState(() => selectedOption = option),
                            onInitialMinutesChanged: (minutes) =>
                                setDialogState(() => initialMinutes = minutes),
                            onFinalMinutesChanged: (minutes) =>
                                setDialogState(() => finalMinutes = minutes),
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
                                      initialStretchSeconds:
                                          initialMinutes * 60,
                                      finalStretchSeconds: finalMinutes * 60,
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
          _buildTabButton(2, 'TODOS OS EXERCÍCIOS'),
          const SizedBox(width: 8),
          _buildTabButton(1, 'PLANOS DE CARDIO'),
          const SizedBox(width: 8),
          _buildTabButton(3, 'DESAFIOS DO MÊS'),
        ],
      ),
    );
  }

  Widget _buildTabButton(int index, String title) {
    final isActive = _activeTab == index;
    return GestureDetector(
      key: ValueKey('cardio-tab-$index'),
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

  Widget _buildAllExercisesView() {
    final exercises = [
      (
        modality: ActivityModality.run,
        title: 'Corrida ao Ar Livre',
        badge: 'GPS ATIVO',
        description:
            'Corrida externa com rastreamento GPS em tempo real, ritmo e calorias.',
        icon: Icons.directions_run,
        isTimeOnly: false,
        defaultMinutes: 30.0,
      ),
      (
        modality: ActivityModality.walk,
        title: 'Caminhada',
        badge: 'GPS ATIVO',
        description:
            'Caminhada externa monitorada com distância por satélite e queima de calorias.',
        icon: Icons.directions_walk,
        isTimeOnly: false,
        defaultMinutes: 30.0,
      ),
      (
        modality: ActivityModality.treadmill,
        title: 'Esteira',
        badge: 'INDOOR • TEMPO',
        description:
            'Treino indoor por tempo sem GPS. Informe a distância do painel ao concluir.',
        icon: Icons.speed,
        isTimeOnly: true,
        defaultMinutes: 30.0,
      ),
      (
        modality: ActivityModality.stationaryBike,
        title: 'Bicicleta Ergométrica',
        badge: 'INDOOR • TEMPO',
        description:
            'Ciclismo indoor ou spinning por tempo para condicionamento e queima calórica.',
        icon: Icons.directions_bike,
        isTimeOnly: true,
        defaultMinutes: 30.0,
      ),
      (
        modality: ActivityModality.jumpRope,
        title: 'Pular Corda',
        badge: 'INDOOR • TEMPO',
        description:
            'Cardio de alta intensidade, agilidade e coordenação motora.',
        icon: Icons.bolt,
        isTimeOnly: true,
        defaultMinutes: 15.0,
      ),
      (
        modality: ActivityModality.plank,
        title: 'Prancha Isométrica',
        badge: 'ISOMETRIA • TEMPO',
        description:
            'Fortalecimento profundo do core, abdômen e estabilização postural.',
        icon: Icons.hourglass_bottom,
        isTimeOnly: true,
        defaultMinutes: 5.0,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TODOS OS EXERCÍCIOS',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            fontFamily: 'Anybody',
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Escolha uma modalidade. Você ajusta tempo, distância e alongamento antes de começar.',
          style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 205,
          ),
          children: [
            for (final item in exercises)
              _buildActivityCatalogCard(
                key: ValueKey('activity-card-${item.modality.name}'),
                title: item.title,
                badge: item.badge,
                description: item.description,
                icon: item.icon,
                isTimeOnly: item.isTimeOnly,
                defaultMinutes: item.defaultMinutes,
                modality: item.modality,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildActivityCatalogCard({
    Key? key,
    required String title,
    required String badge,
    required String description,
    required IconData icon,
    required bool isTimeOnly,
    required double defaultMinutes,
    required ActivityModality modality,
  }) {
    return Material(
      key: key,
      color: AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _startCatalogActivity(
          title: title,
          badge: badge,
          description: description,
          modality: modality,
          isTimeOnly: isTimeOnly,
          defaultMinutes: defaultMinutes,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.15),
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      color: AppColors.primaryContainer,
                      size: 22,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Anybody',
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                badge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primaryContainer,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 14,
                    color: AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      isTimeOnly ? '${defaultMinutes.toInt()} min' : 'Livre',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      size: 16,
                      color: AppColors.onPrimaryFixed,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'INICIAR',
                      style: TextStyle(
                        color: AppColors.onPrimaryFixed,
                        fontFamily: 'Anybody',
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _startCatalogActivity({
    required String title,
    required String badge,
    required String description,
    required ActivityModality modality,
    required bool isTimeOnly,
    required double defaultMinutes,
  }) async {
    final intervals = await showActivitySetupSheet(
      context,
      title: title,
      description: description,
      badge: badge,
      modality: modality,
      isTimeOnly: isTimeOnly,
      defaultMinutes: defaultMinutes,
    );
    if (intervals == null || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CorridaAtivaScreen(
          title: title,
          modality: modality,
          intervals: intervals,
          askStretching: false,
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
    final valueLabel = _quickIsDistanceMode
        ? '${_quickValue.toStringAsFixed(_quickValue % 1 == 0 ? 0 : 1)} KM'
        : '${_quickValue.toInt()} MIN';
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
        const SizedBox(height: 36),

        Center(
          child: Column(
            children: [
              Icon(headerIcon, size: 80, color: AppColors.onSurfaceVariant),
              const SizedBox(height: 24),
              InkWell(
                key: const ValueKey('quick-value-editor'),
                borderRadius: BorderRadius.circular(16),
                onTap: () async {
                  final next = await showValueInputDialog(
                    context,
                    title: _quickIsDistanceMode
                        ? 'Distância alvo'
                        : 'Duração da atividade',
                    initialValue: _quickValue,
                    isDistance: _quickIsDistanceMode,
                  );
                  if (next == null || !mounted) return;
                  setState(() => _quickValue = next);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          valueLabel,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 52,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'JetBrains Mono',
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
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
          value: _quickValue.clamp(
            _quickIsDistanceMode ? 1.0 : 5.0,
            _quickIsDistanceMode ? 42.0 : 120.0,
          ),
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
    final treadmillPlans = customPlans
        .asMap()
        .entries
        .where((e) => e.value.modality == ActivityModality.treadmill)
        .toList();
    final isAerobics = _activeTab == 1;

    final showRun =
        isAerobics &&
        (_selectedModalityFilter == null ||
            _selectedModalityFilter == ActivityModality.run);
    final showTreadmill =
        isAerobics &&
        (_selectedModalityFilter == null ||
            _selectedModalityFilter == ActivityModality.treadmill);
    final hasFilteredCustom =
        (showRun && runPlans.isNotEmpty) ||
        (showTreadmill && treadmillPlans.isNotEmpty);
    final hasAnyCustomForTab = runPlans.isNotEmpty || treadmillPlans.isNotEmpty;
    final emptyCustomText = _selectedModalityFilter == ActivityModality.run
        ? 'Nenhum treino de Corrida encontrado.'
        : _selectedModalityFilter == ActivityModality.treadmill
        ? 'Nenhum treino de Esteira encontrado.'
        : 'Nenhum treino de Corrida ou Esteira encontrado.';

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
                  'STRIDE PRO',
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
        actions: const [ProfileAvatarButton()],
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
                if (!(_collapsedSections['plan_esteira'] ?? false)) ...[
                  TrainingPlanCard(
                    title: '5 km na Esteira',
                    level: 'INICIANTE → INTERMEDIÁRIO',
                    description:
                        'Plano progressivo de 8 semanas, sem inclinação. O app informa apenas a velocidade em km/h, o próximo ajuste e permite confirmar a distância real mostrada no painel da esteira.',
                    duration: '8 SEM',
                    isActive: true,
                    plan: plan5km,
                    isFollowed: _selectedPlanTitle == plan5km.title,
                    onToggleFollow: () => _toggleFollowPlan(plan5km.title),
                  ),
                  const SizedBox(height: 12),
                  TrainingPlanCard(
                    title: 'TAF na Esteira',
                    level: 'INICIANTE → AVANÇADO',
                    description:
                        'Plano de 24 semanas para chegar aos 3 km em 12 min (15 km/h) no TAF. Três sessões por semana, todas com no máximo 30 min e sem inclinação.',
                    duration: '24 SEM',
                    isActive: true,
                    plan: planTafTreadmill,
                    isFollowed: _selectedPlanTitle == planTafTreadmill.title,
                    onToggleFollow: () =>
                        _toggleFollowPlan(planTafTreadmill.title),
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
              ],
            ] else if (_activeTab == 2) ...[
              _buildAllExercisesView(),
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
}

class _ModalityFilterItem {
  final String label;
  final ActivityModality? modality;
  final IconData icon;

  _ModalityFilterItem({required this.label, this.modality, required this.icon});
}
