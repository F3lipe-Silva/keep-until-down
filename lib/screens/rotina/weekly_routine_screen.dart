import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_theme.dart';
import '../../models/weekly_routine.dart';
import '../../repositories/weekly_routine_repository.dart';
import '../../repositories/gym_repository.dart';
import '../../repositories/workout_repository.dart';
import '../../models/gym_workout.dart';
import '../../models/activity_modality.dart';
import '../../models/workout_interval.dart';
import '../corrida_ativa/corrida_ativa_screen.dart';
import '../academia/active_gym_screen.dart';
import '../../widgets/profile_avatar_button.dart';
import 'cardio_plan_helper.dart';

class WeeklyRoutineScreen extends StatefulWidget {
  const WeeklyRoutineScreen({super.key});

  @override
  State<WeeklyRoutineScreen> createState() => WeeklyRoutineScreenState();
}

class WeeklyRoutineScreenState extends State<WeeklyRoutineScreen> {
  final List<String> _weekdays = [
    'Domingo',
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
  ];

  final List<String> _weekdayAbbr = [
    'DOM',
    'SEG',
    'TER',
    'QUA',
    'QUI',
    'SEX',
    'SAB',
  ];

  final Map<int, GlobalKey> _dayKeys = {
    for (var index = 0; index < 7; index++) index: GlobalKey(),
  };
  bool _positionedOnToday = false;
  bool _focusScheduled = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await WeeklyRoutineRepository().load();
    await GymRepository().loadAll();
    if (!mounted) return;
    setState(() {});
    _scheduleFocusToday();
  }

  /// Called by the main navigation every time the Rotina tab is selected.
  /// Uses a zero-duration jump so the day is already in place when the tab
  /// becomes visible, without an animation.
  void focusToday() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusTodayNow();
    });
  }

  void _scheduleFocusToday() {
    if (_positionedOnToday || _focusScheduled) return;
    _focusScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusScheduled = false;
      if (mounted) _focusTodayNow();
    });
  }

  void _focusTodayNow() {
    final dayContext = _dayKeys[_todayDayIndex]?.currentContext;
    if (dayContext == null) return;
    _positionedOnToday = true;
    Scrollable.ensureVisible(
      dayContext,
      duration: Duration.zero,
      alignment: 0.04,
      alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
    );
  }

  int get _todayDayIndex {
    final now = DateTime.now();
    return now.weekday % 7; // Sunday = 0, Monday = 1, ..., Saturday = 6
  }

  Color _getTypeColor(String type, String? cardioType) {
    if (type == 'rest') {
      return AppColors.onSurfaceVariant.withValues(alpha: 0.6);
    }
    if (type == 'gym') return AppColors.primaryContainer; // Neon green
    if (type == 'custom') return const Color(0xFFFFD600); // Yellow/Gold

    // Cardio type colors
    switch (cardioType) {
      case 'run':
        return const Color(0xFF00E5FF); // Cyan
      case 'treadmill':
        return AppColors.primaryContainer;
      case 'walk':
        return const Color(0xFF00E676); // Lime Green
      case 'bike':
        return const Color(0xFFFF9100); // Orange
      case 'jumprope':
        return const Color(0xFFD500F9); // Magenta
      case 'plank':
        return const Color(0xFFFF1744); // Red
      case 'pushup':
        return const Color(0xFF2979FF); // Blue
      default:
        return AppColors.primaryContainer;
    }
  }

  IconData _getTypeIcon(String type, String? cardioType) {
    if (type == 'rest') return Icons.hotel;
    if (type == 'gym') return Icons.fitness_center;
    if (type == 'custom') return Icons.dashboard_customize;

    switch (cardioType) {
      case 'run':
        return Icons.directions_run;
      case 'treadmill':
        return Icons.speed;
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

  String _getTypeLabel(String type, String? cardioType) {
    if (type == 'rest') return 'Descanso';
    if (type == 'gym') return 'Academia';
    if (type == 'custom') return 'Personalizado';

    switch (cardioType) {
      case 'run':
        return 'Corrida';
      case 'treadmill':
        return 'Esteira';
      case 'walk':
        return 'Caminhada';
      case 'bike':
        return 'Ergométrica';
      case 'jumprope':
        return 'Pular Corda';
      case 'plank':
        return 'Prancha';
      case 'pushup':
        return 'Flexões';
      default:
        return 'Cardio';
    }
  }

  Future<void> _startWorkout(WeeklyRoutineDay day) async {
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Crie uma Ficha de Treino na aba Academia primeiro!'),
            backgroundColor: Colors.redAccent,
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
      ActivityModality modality = cardioTypeToModality(day.cardioType);
      String title = day.title;

      List<WorkoutInterval> intervals = [];

      // Try to use a linked training plan
      final planInfo = findPlanByTitle(day.planTitle);
      final session = (planInfo != null)
          ? findSessionInPlan(
              planInfo.plan,
              day.planWeekIndex,
              day.planSessionIndex,
            )
          : null;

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

      final navContext = context;
      final stretched = await CorridaAtivaScreen.showPreWorkoutDialog(
        navContext,
        title,
        intervals,
        modality,
      );
      if (stretched == null || !navContext.mounted) return;
      Navigator.of(navContext)
          .push(
            MaterialPageRoute(
              builder: (context) => CorridaAtivaScreen(
                title: title,
                planTitle: session != null ? planInfo?.plan.title : null,
                modality: modality,
                intervals: stretched,
                askStretching: false,
              ),
            ),
          )
          .then((_) => _loadData());
    }
  }

  void _openEditDialog(WeeklyRoutineDay day) {
    final sheets = GymRepository().sheets;

    // Form variables
    String type = day.type;
    String? selectedSheetId = day.gymSheetId;
    if (selectedSheetId == null && sheets.isNotEmpty) {
      selectedSheetId = sheets.first.id;
    }
    String cardioType = day.cardioType ?? 'run';
    String? selectedPlanTitle = day.planTitle;
    int? selectedWeekIndex = day.planWeekIndex;
    int? selectedSessionIndex = day.planSessionIndex;
    final minutesController = TextEditingController(
      text: (day.targetMinutes ?? 30).toString(),
    );
    final kmController = TextEditingController(
      text: (day.targetKm ?? 5.0).toString(),
    );
    final titleController = TextEditingController(text: day.title);
    final notesController = TextEditingController(text: day.notes ?? '');

    bool isDistanceMode = day.targetKm != null && day.targetKm! > 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final double keyboardHeight = MediaQuery.of(
              context,
            ).viewInsets.bottom;

            return Container(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + keyboardHeight),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.3,
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      'EDITAR ROTINA: ${_weekdays[day.dayIndex].toUpperCase()}',
                      style: const TextStyle(
                        fontFamily: 'Anybody',
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryContainer,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Type selector
                    const Text(
                      'TIPO DE ATIVIDADE',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildTypeOption(
                          setModalState,
                          'Descanso',
                          'rest',
                          type,
                          Icons.hotel,
                          () {
                            type = 'rest';
                          },
                        ),
                        _buildTypeOption(
                          setModalState,
                          'Academia',
                          'gym',
                          type,
                          Icons.fitness_center,
                          () {
                            type = 'gym';
                          },
                        ),
                        _buildTypeOption(
                          setModalState,
                          'Cardio',
                          'cardio',
                          type,
                          Icons.speed,
                          () {
                            type = 'cardio';
                          },
                        ),
                        _buildTypeOption(
                          setModalState,
                          'Outro',
                          'custom',
                          type,
                          Icons.dashboard_customize,
                          () {
                            type = 'custom';
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Gym Sheet Selector
                    if (type == 'gym') ...[
                      if (sheets.isEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.redAccent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Text(
                            'Nenhuma ficha de academia encontrada. Crie uma na aba Academia primeiro!',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ] else ...[
                        const Text(
                          'SELECIONE A FICHA',
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          borderRadius: BorderRadius.circular(20),
                          menuMaxHeight: 340,
                          initialValue: selectedSheetId,
                          dropdownColor: AppColors.surfaceContainerHigh,
                          decoration: const InputDecoration(
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(16),
                              ),
                              borderSide: BorderSide(
                                color: AppColors.outlineVariant,
                              ),
                            ),
                          ),
                          style: const TextStyle(color: AppColors.primary),
                          items: sheets.map((sheet) {
                            return DropdownMenuItem(
                              value: sheet.id,
                              child: Text(sheet.name),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setModalState(() {
                              selectedSheetId = val;
                            });
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],

                    // Cardio Sub-options
                    if (type == 'cardio') ...[
                      const Text(
                        'MODALIDADE DE CARDIO',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        borderRadius: BorderRadius.circular(20),
                        menuMaxHeight: 340,
                        initialValue: cardioType,
                        dropdownColor: AppColors.surfaceContainerHigh,
                        decoration: const InputDecoration(
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                            borderSide: BorderSide(
                              color: AppColors.outlineVariant,
                            ),
                          ),
                        ),
                        style: const TextStyle(color: AppColors.primary),
                        items: const [
                          DropdownMenuItem(
                            value: 'run',
                            child: Text('Corrida'),
                          ),
                          DropdownMenuItem(
                            value: 'treadmill',
                            child: Text('Esteira'),
                          ),
                          DropdownMenuItem(
                            value: 'walk',
                            child: Text('Caminhada'),
                          ),
                          DropdownMenuItem(
                            value: 'bike',
                            child: Text('Bicicleta/Ergométrica'),
                          ),
                          DropdownMenuItem(
                            value: 'plank',
                            child: Text('Prancha'),
                          ),
                          DropdownMenuItem(
                            value: 'jumprope',
                            child: Text('Pular Corda'),
                          ),
                          DropdownMenuItem(
                            value: 'pushup',
                            child: Text('Flexões/Calistenia'),
                          ),
                        ],
                        onChanged: (val) {
                          setModalState(() {
                            cardioType = val ?? 'run';
                            if (cardioType == 'treadmill') {
                              isDistanceMode = false;
                            }
                            // Reset plan selection when modality changes
                            selectedPlanTitle = null;
                            selectedWeekIndex = null;
                            selectedSessionIndex = null;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // Training Plan selection
                      const Text(
                        'VINCULAR PLANO DE TREINO (OPCIONAL)',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String?>(
                        borderRadius: BorderRadius.circular(20),
                        menuMaxHeight: 340,
                        initialValue: selectedPlanTitle,
                        dropdownColor: AppColors.surfaceContainerHigh,
                        decoration: const InputDecoration(
                          hintText: 'Nenhum (configurar manual)',
                          hintStyle: TextStyle(
                            color: AppColors.onSurfaceVariant,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                            borderSide: BorderSide(
                              color: AppColors.outlineVariant,
                            ),
                          ),
                        ),
                        style: const TextStyle(color: AppColors.primary),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Nenhum (configurar manual)'),
                          ),
                          ...getPlansForCardioType(cardioType).map((p) {
                            return DropdownMenuItem(
                              value: p.plan.title,
                              child: Text(p.label),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          setModalState(() {
                            selectedPlanTitle = val;
                            selectedWeekIndex = val != null ? 0 : null;
                            selectedSessionIndex = val != null ? 0 : null;
                          });
                        },
                      ),

                      // If a plan is selected, show week and session selectors
                      if (selectedPlanTitle != null) ...[
                        const SizedBox(height: 16),
                        Builder(
                          builder: (ctx) {
                            final planInfo = findPlanByTitle(selectedPlanTitle);
                            if (planInfo == null) {
                              return const SizedBox.shrink();
                            }
                            final plan = planInfo.plan;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'SEMANA DO PLANO',
                                  style: TextStyle(
                                    color: AppColors.onSurfaceVariant,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<int>(
                                  borderRadius: BorderRadius.circular(20),
                                  menuMaxHeight: 340,
                                  initialValue: selectedWeekIndex,
                                  dropdownColor: AppColors.surfaceContainerHigh,
                                  decoration: const InputDecoration(
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(16),
                                      ),
                                      borderSide: BorderSide(
                                        color: AppColors.outlineVariant,
                                      ),
                                    ),
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                  ),
                                  items: List.generate(plan.weeks.length, (i) {
                                    return DropdownMenuItem(
                                      value: i,
                                      child: Text(
                                        'Semana ${i + 1} - ${plan.weeks[i].focus}',
                                      ),
                                    );
                                  }),
                                  onChanged: (val) {
                                    setModalState(() {
                                      selectedWeekIndex = val;
                                      selectedSessionIndex = 0;
                                    });
                                  },
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'SESSÃO DO PLANO',
                                  style: TextStyle(
                                    color: AppColors.onSurfaceVariant,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<int>(
                                  borderRadius: BorderRadius.circular(20),
                                  menuMaxHeight: 340,
                                  initialValue: selectedSessionIndex,
                                  dropdownColor: AppColors.surfaceContainerHigh,
                                  decoration: const InputDecoration(
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.all(
                                        Radius.circular(16),
                                      ),
                                      borderSide: BorderSide(
                                        color: AppColors.outlineVariant,
                                      ),
                                    ),
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                  ),
                                  items:
                                      (selectedWeekIndex != null &&
                                          selectedWeekIndex! <
                                              plan.weeks.length)
                                      ? () {
                                          final currentWeek =
                                              plan.weeks[selectedWeekIndex!];
                                          // Find first uncompleted session across all weeks
                                          (int, int)? nextSession;
                                          for (
                                            int w = 0;
                                            w < plan.weeks.length;
                                            w++
                                          ) {
                                            final wk = plan.weeks[w];
                                            for (
                                              int s = 0;
                                              s < wk.workouts.length;
                                              s++
                                            ) {
                                              final searchTitle =
                                                  'Semana ${wk.weekNumber} - ${wk.workouts[s].title}';
                                              if (!WorkoutRepository()
                                                  .isPlanSessionCompleted(
                                                    planTitle: plan.title,
                                                    title: searchTitle,
                                                    modality:
                                                        wk.workouts[s].modality,
                                                  )) {
                                                nextSession = (w, s);
                                                break;
                                              }
                                            }
                                            if (nextSession != null) break;
                                          }
                                          return List.generate(currentWeek.workouts.length, (
                                            i,
                                          ) {
                                            final session =
                                                currentWeek.workouts[i];
                                            final searchTitle =
                                                'Semana ${currentWeek.weekNumber} - ${session.title}';
                                            final isCompleted =
                                                WorkoutRepository()
                                                    .isPlanSessionCompleted(
                                                      planTitle: plan.title,
                                                      title: searchTitle,
                                                      modality:
                                                          session.modality,
                                                    );
                                            final isNext =
                                                nextSession != null &&
                                                nextSession.$1 ==
                                                    selectedWeekIndex &&
                                                nextSession.$2 == i;

                                            // Compute if session is locked (not completed + previous not completed)
                                            bool isLocked = false;
                                            if (!isCompleted) {
                                              if (selectedWeekIndex == 0 &&
                                                  i == 0) {
                                                isLocked = false;
                                              } else if (i > 0) {
                                                final prevSearchTitle =
                                                    'Semana ${currentWeek.weekNumber} - ${currentWeek.workouts[i - 1].title}';
                                                isLocked = !WorkoutRepository()
                                                    .isPlanSessionCompleted(
                                                      planTitle: plan.title,
                                                      title: prevSearchTitle,
                                                      modality: currentWeek
                                                          .workouts[i - 1]
                                                          .modality,
                                                    );
                                              } else {
                                                final prevWeek = plan
                                                    .weeks[selectedWeekIndex! - 1];
                                                final lastTitle =
                                                    'Semana ${prevWeek.weekNumber} - ${prevWeek.workouts.last.title}';
                                                isLocked = !WorkoutRepository()
                                                    .isPlanSessionCompleted(
                                                      planTitle: plan.title,
                                                      title: lastTitle,
                                                      modality: prevWeek
                                                          .workouts
                                                          .last
                                                          .modality,
                                                    );
                                              }
                                            }
                                            if (isNext) isLocked = false;

                                            return DropdownMenuItem(
                                              value: i,
                                              child: Row(
                                                children: [
                                                  if (isCompleted)
                                                    const Icon(
                                                      Icons.check_circle,
                                                      size: 16,
                                                      color: AppColors
                                                          .primaryContainer,
                                                    ),
                                                  if (isNext)
                                                    const Icon(
                                                      Icons.play_circle_fill,
                                                      size: 16,
                                                      color: AppColors
                                                          .primaryContainer,
                                                    ),
                                                  if (isLocked)
                                                    const Icon(
                                                      Icons.lock_outline,
                                                      size: 14,
                                                      color: AppColors
                                                          .onSurfaceVariant,
                                                    ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    isNext
                                                        ? 'PRÓXIMO: ${session.title}'
                                                        : session.title,
                                                    style: TextStyle(
                                                      color: isCompleted
                                                          ? AppColors
                                                                .onSurfaceVariant
                                                          : (isNext
                                                                ? AppColors
                                                                      .primaryContainer
                                                                : (isLocked
                                                                      ? AppColors
                                                                            .onSurfaceVariant
                                                                      : AppColors
                                                                            .primary)),
                                                      fontWeight: isNext
                                                          ? FontWeight.w900
                                                          : (isCompleted
                                                                ? FontWeight
                                                                      .normal
                                                                : FontWeight
                                                                      .bold),
                                                      decoration: isCompleted
                                                          ? TextDecoration
                                                                .lineThrough
                                                          : null,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          });
                                        }()
                                      : [],
                                  onChanged: (val) {
                                    setModalState(() {
                                      selectedSessionIndex = val;
                                    });
                                  },
                                ),
                              ],
                            );
                          },
                        ),
                      ],

                      // Duration or Distance settings (only when no plan is selected)
                      if (selectedPlanTitle == null) ...[
                        const SizedBox(height: 16),
                        if (cardioType == 'treadmill' ||
                            cardioType == 'run' ||
                            cardioType == 'walk' ||
                            cardioType == 'bike') ...[
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  label: const Text('Tempo'),
                                  selected: !isDistanceMode,
                                  selectedColor: AppColors.primaryContainer,
                                  labelStyle: TextStyle(
                                    color: !isDistanceMode
                                        ? AppColors.onPrimaryFixed
                                        : AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  onSelected: (selected) {
                                    setModalState(() {
                                      isDistanceMode = false;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ChoiceChip(
                                  label: const Text('Distância'),
                                  selected: isDistanceMode,
                                  selectedColor: AppColors.primaryContainer,
                                  labelStyle: TextStyle(
                                    color: isDistanceMode
                                        ? AppColors.onPrimaryFixed
                                        : AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  onSelected: cardioType == 'treadmill'
                                      ? null
                                      : (selected) {
                                          setModalState(() {
                                            isDistanceMode = true;
                                          });
                                        },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],

                        if (isDistanceMode &&
                            (cardioType == 'run' ||
                                cardioType == 'walk' ||
                                cardioType == 'bike')) ...[
                          TextField(
                            controller: kmController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Meta de Distância (KM)',
                              labelStyle: TextStyle(
                                color: AppColors.onSurfaceVariant,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(16),
                                ),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(16),
                                ),
                                borderSide: BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontFamily: 'JetBrains Mono',
                            ),
                          ),
                        ] else ...[
                          TextField(
                            controller: minutesController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Meta de Duração (Minutos)',
                              labelStyle: TextStyle(
                                color: AppColors.onSurfaceVariant,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(16),
                                ),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(16),
                                ),
                                borderSide: BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontFamily: 'JetBrains Mono',
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 16),
                    ],

                    // Title field (only for custom type)
                    if (type == 'custom') ...[
                      TextField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Título da Atividade',
                          labelStyle: TextStyle(
                            color: AppColors.onSurfaceVariant,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                            borderSide: BorderSide(
                              color: AppColors.outlineVariant,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                            borderSide: BorderSide(
                              color: AppColors.primaryContainer,
                            ),
                          ),
                        ),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontFamily: 'Anybody',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Notes
                    TextField(
                      controller: notesController,
                      decoration: const InputDecoration(
                        labelText: 'Observações / Instruções',
                        labelStyle: TextStyle(
                          color: AppColors.onSurfaceVariant,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide(
                            color: AppColors.outlineVariant,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide(
                            color: AppColors.primaryContainer,
                          ),
                        ),
                      ),
                      style: const TextStyle(color: AppColors.primary),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 32),

                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: AppColors.outlineVariant,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text(
                              'CANCELAR',
                              style: TextStyle(color: AppColors.primary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryContainer,
                              foregroundColor: AppColors.onPrimaryFixed,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            onPressed: () async {
                              // Build final title
                              String finalTitle = titleController.text.trim();
                              if (type == 'gym') {
                                if (sheets.isNotEmpty) {
                                  final s = sheets.firstWhere(
                                    (sheet) => sheet.id == selectedSheetId,
                                  );
                                  finalTitle = s.name;
                                } else {
                                  finalTitle = 'Treino Academia';
                                }
                              } else if (type == 'cardio') {
                                if (selectedPlanTitle != null) {
                                  final planInfo = findPlanByTitle(
                                    selectedPlanTitle,
                                  );
                                  final session = (planInfo != null)
                                      ? findSessionInPlan(
                                          planInfo.plan,
                                          selectedWeekIndex,
                                          selectedSessionIndex,
                                        )
                                      : null;
                                  if (session != null) {
                                    finalTitle =
                                        'Semana ${(selectedWeekIndex ?? 0) + 1} - ${session.title}';
                                  } else {
                                    finalTitle = _getTypeLabel(
                                      type,
                                      cardioType,
                                    );
                                  }
                                } else {
                                  finalTitle = _getTypeLabel(type, cardioType);
                                }
                              } else if (finalTitle.isEmpty) {
                                if (type == 'rest') {
                                  finalTitle = 'Descanso';
                                } else {
                                  finalTitle = 'Treino';
                                }
                              }

                              final minutes = int.tryParse(
                                minutesController.text,
                              );
                              final km = double.tryParse(kmController.text);

                              final newDay = WeeklyRoutineDay(
                                dayIndex: day.dayIndex,
                                title: finalTitle,
                                type: type,
                                gymSheetId: type == 'gym'
                                    ? selectedSheetId
                                    : null,
                                cardioType: type == 'cardio'
                                    ? cardioType
                                    : null,
                                targetMinutes:
                                    type == 'cardio' &&
                                        selectedPlanTitle == null &&
                                        !isDistanceMode
                                    ? minutes
                                    : null,
                                targetKm:
                                    type == 'cardio' &&
                                        selectedPlanTitle == null &&
                                        isDistanceMode &&
                                        (cardioType == 'run' ||
                                            cardioType == 'walk' ||
                                            cardioType == 'bike')
                                    ? km
                                    : null,
                                notes: notesController.text.trim().isEmpty
                                    ? null
                                    : notesController.text.trim(),
                                planTitle: type == 'cardio'
                                    ? selectedPlanTitle
                                    : null,
                                planWeekIndex:
                                    type == 'cardio' &&
                                        selectedPlanTitle != null
                                    ? selectedWeekIndex
                                    : null,
                                planSessionIndex:
                                    type == 'cardio' &&
                                        selectedPlanTitle != null
                                    ? selectedSessionIndex
                                    : null,
                              );

                              await WeeklyRoutineRepository().updateDay(newDay);
                              if (context.mounted) {
                                Navigator.of(ctx).pop();
                              }
                              _loadData();
                            },
                            child: const Text(
                              'SALVAR',
                              style: TextStyle(fontWeight: FontWeight.bold),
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

  Widget _buildTypeOption(
    StateSetter setModalState,
    String label,
    String value,
    String currentType,
    IconData icon,
    VoidCallback onTap,
  ) {
    final isSelected = value == currentType;
    return Column(
      children: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            shape: const CircleBorder(),
            padding: const EdgeInsets.all(16),
            backgroundColor: isSelected
                ? AppColors.primaryContainer
                : AppColors.surfaceContainer,
            foregroundColor: isSelected
                ? AppColors.onPrimaryFixed
                : AppColors.primary,
          ),
          onPressed: () {
            setModalState(onTap);
          },
          child: Icon(icon, size: 20),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: isSelected
                ? AppColors.primaryContainer
                : AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final routineDays = WeeklyRoutineRepository().routineDays;
    final todayIdx = _todayDayIndex;
    if (routineDays.isNotEmpty) _scheduleFocusToday();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'ROTINA SEMANAL',
          style: TextStyle(
            fontFamily: 'Anybody',
            fontWeight: FontWeight.w900,
            fontSize: 22,
            color: AppColors.primary,
            fontStyle: FontStyle.italic,
          ),
        ),
        actions: const [ProfileAvatarButton()],
      ),
      body: routineDays.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryContainer,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: List.generate(7, (index) {
                final day = routineDays[index];
                final isToday = day.dayIndex == todayIdx;
                final typeColor = _getTypeColor(day.type, day.cardioType);
                final typeIcon = _getTypeIcon(day.type, day.cardioType);
                final typeLabel = _getTypeLabel(day.type, day.cardioType);

                return Container(
                  key: _dayKeys[index],
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: isToday
                        ? AppColors.surfaceContainerHigh.withValues(alpha: 0.8)
                        : AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isToday
                          ? AppColors.primaryContainer.withValues(alpha: 0.5)
                          : AppColors.outlineVariant.withValues(alpha: 0.15),
                      width: isToday ? 2.0 : 1.0,
                    ),
                    boxShadow: isToday
                        ? [
                            BoxShadow(
                              color: AppColors.primaryContainer.withValues(
                                alpha: 0.08,
                              ),
                              blurRadius: 8,
                              spreadRadius: 1,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Weekday label
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _weekdayAbbr[day.dayIndex],
                              style: TextStyle(
                                fontSize: 24,
                                fontFamily: 'Anybody',
                                fontWeight: FontWeight.w900,
                                color: isToday
                                    ? AppColors.primaryContainer
                                    : AppColors.primary,
                              ),
                            ),
                            if (isToday)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'HOJE',
                                  style: TextStyle(
                                    color: AppColors.onPrimaryFixed,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'JetBrains Mono',
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 16),

                        // Vertical divider
                        Container(
                          width: 1,
                          height: 50,
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.3,
                          ),
                        ),
                        const SizedBox(width: 16),

                        // Center content
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Icon(typeIcon, size: 14, color: typeColor),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      typeLabel.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: typeColor,
                                        fontSize: 10,
                                        fontFamily: 'JetBrains Mono',
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                day.title,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (day.type == 'cardio') ...[
                                const SizedBox(height: 2),
                                if (day.planTitle != null &&
                                    day.planWeekIndex != null)
                                  Text(
                                    'Plano: ${day.planTitle} • Semana ${day.planWeekIndex! + 1}',
                                    style: const TextStyle(
                                      color: AppColors.primaryContainer,
                                      fontSize: 11,
                                      fontFamily: 'JetBrains Mono',
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                else
                                  Text(
                                    day.targetKm != null && day.targetKm! > 0
                                        ? 'Meta: ${day.targetKm} KM'
                                        : 'Meta: ${day.targetMinutes} MIN',
                                    style: const TextStyle(
                                      color: AppColors.onSurfaceVariant,
                                      fontSize: 11,
                                      fontFamily: 'JetBrains Mono',
                                    ),
                                  ),
                              ] else if (day.type == 'gym' &&
                                  day.gymSheetId != null) ...[
                                const SizedBox(height: 2),
                                Builder(
                                  builder: (ctx) {
                                    final sheets = GymRepository().sheets;
                                    final sheetName = sheets
                                        .where((s) => s.id == day.gymSheetId)
                                        .firstOrNull
                                        ?.name;
                                    if (sheetName == null) {
                                      return const SizedBox.shrink();
                                    }
                                    return Text(
                                      sheetName,
                                      style: const TextStyle(
                                        color: AppColors.primaryContainer,
                                        fontSize: 11,
                                        fontFamily: 'JetBrains Mono',
                                        fontWeight: FontWeight.bold,
                                      ),
                                    );
                                  },
                                ),
                              ],
                              if (day.notes != null &&
                                  day.notes!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  day.notes!,
                                  style: TextStyle(
                                    color: AppColors.onSurfaceVariant
                                        .withValues(alpha: 0.8),
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Right actions (Iniciar and/or Editar)
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit_note,
                                color: AppColors.onSurfaceVariant,
                              ),
                              onPressed: () => _openEditDialog(day),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            if (isToday &&
                                (day.type == 'gym' ||
                                    day.type == 'cardio')) ...[
                              const SizedBox(height: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryContainer,
                                  foregroundColor: AppColors.onPrimaryFixed,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                onPressed: () => _startWorkout(day),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.play_arrow, size: 12),
                                    SizedBox(width: 2),
                                    Text(
                                      'INICIAR',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'JetBrains Mono',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
    );
  }
}
