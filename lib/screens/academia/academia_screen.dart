import 'package:flutter/material.dart';
import 'package:appwrite/appwrite.dart' show ID;
import '../../theme/app_theme.dart';
import '../../repositories/gym_repository.dart';
import '../../models/gym_workout.dart';
import '../../services/ai_program_generator.dart';
import 'create_ficha_screen.dart';
import 'active_gym_screen.dart';
import 'widgets/exercise_library_view.dart';

class AcademiaScreen extends StatefulWidget {
  const AcademiaScreen({super.key});

  @override
  State<AcademiaScreen> createState() => _AcademiaScreenState();
}

class _AcademiaScreenState extends State<AcademiaScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await GymRepository().loadAll();
    setState(() {});
  }

  void _confirmDeleteSheet(BuildContext context, GymWorkoutSheet sheet) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Excluir Ficha',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
        ),
        content: Text(
          'Tem certeza que deseja excluir a ficha "${sheet.name}"?',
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
              await GymRepository().deleteSheet(sheet.id);
              _loadData();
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

  String _formatLastCompleted(DateTime? date) {
    if (date == null) return 'Nunca realizado';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    return 'Último treino: $day/$month/$year';
  }

  void _showWorkoutPreview(
    BuildContext context,
    GymWorkoutSheet sheet, {
    required bool isPreset,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final totalSets = sheet.exercises.fold(
          0,
          (sum, e) => sum + e.sets.length,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sheet.name.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Anybody',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: AppColors.onSurfaceVariant,
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${sheet.exercises.length} Exercícios • $totalSets Séries',
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              const Divider(color: AppColors.outlineVariant, height: 1),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: sheet.exercises.length,
                  separatorBuilder: (_, _) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(color: AppColors.outlineVariant, height: 1),
                  ),
                  itemBuilder: (_, idx) {
                    final ex = sheet.exercises[idx];
                    final exSets = ex.sets.length;
                    final totalReps = ex.sets.fold(0, (sum, s) => sum + s.reps);
                    final hasWeight = ex.sets.any((s) => s.weight > 0);
                    return Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withValues(
                              alpha: 0.2,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${idx + 1}',
                            style: const TextStyle(
                              color: AppColors.primaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex.exercise.name,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$exSets séries • $totalReps reps${hasWeight ? ' • ${ex.sets.map((s) => '${s.weight.toStringAsFixed(0)}kg').join(' / ')}' : ''}',
                                style: TextStyle(
                                  color: AppColors.onSurfaceVariant.withValues(
                                    alpha: 0.7,
                                  ),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              // Rest settings
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.outlineVariant.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      color: AppColors.primaryContainer,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Descanso: ${sheet.restBetweenSets}s séries / ${sheet.restBetweenExercises}s exercícios',
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _showRestSettingsDialog(
                        context,
                        sheet,
                        isPreset: isPreset,
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'EDITAR',
                        style: TextStyle(
                          color: AppColors.primaryContainer,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.onSurfaceVariant,
                        side: BorderSide(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.3,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'CANCELAR',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _startWorkout(context, sheet, isPreset: isPreset);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.onPrimaryFixed,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'INICIAR TREINO',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRestSettingsDialog(
    BuildContext context,
    GymWorkoutSheet sheet, {
    required bool isPreset,
  }) {
    int tempSets = sheet.restBetweenSets;
    int tempExercises = sheet.restBetweenExercises;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          title: const Text(
            'TEMPO DE DESCANSO',
            style: TextStyle(
              color: AppColors.primary,
              fontFamily: 'Anybody',
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Ajuste o tempo de descanso entre séries e entre exercícios.',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              _buildRestRow(
                label: 'ENTRE SÉRIES',
                value: tempSets,
                onChanged: (v) => setDialogState(() => tempSets = v),
              ),
              const SizedBox(height: 20),
              _buildRestRow(
                label: 'ENTRE EXERCÍCIOS',
                value: tempExercises,
                onChanged: (v) => setDialogState(() => tempExercises = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'CANCELAR',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedSheet = GymWorkoutSheet(
                  id: sheet.id,
                  name: sheet.name,
                  exercises: sheet.exercises,
                  lastCompleted: sheet.lastCompleted,
                  restBetweenSets: tempSets,
                  restBetweenExercises: tempExercises,
                );
                if (isPreset) {
                  await GymRepository().addSheet(updatedSheet);
                } else {
                  await GymRepository().updateSheet(updatedSheet);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                _loadData();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryFixed,
              ),
              child: const Text(
                'SALVAR',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showGenerateProgramDialog(BuildContext context) {
    String goal = 'hipertrofia';
    String level = 'Intermediário';
    final equipment = <String>[];
    int weeks = 4;
    int daysPerWeek = 3;

    final goals = ['hipertrofia', 'forca', 'perda de peso', 'resistencia'];
    final levels = ['Iniciante', 'Intermediário', 'Avançado'];
    final allEquipment = [
      'Barra',
      'Halteres',
      'Polia',
      'Máquina',
      'Peso Corporal',
      'Barra Fixa',
      'Barras Paralelas',
      'Elástico',
      'Kettlebell',
      'Banco',
      'Corda',
    ];
    bool isGenerating = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 8),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'GERAR PROGRAMA COM IA',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontFamily: 'Anybody',
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildDropdown<String>(
                      label: 'OBJETIVO',
                      value: goal,
                      items: goals,
                      onChanged: (v) => setDialogState(() => goal = v!),
                    ),
                    const SizedBox(height: 16),
                    _buildDropdown<String>(
                      label: 'NÍVEL',
                      value: level,
                      items: levels,
                      onChanged: (v) => setDialogState(() => level = v!),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      children: allEquipment.map((eq) {
                        final selected = equipment.contains(eq);
                        return FilterChip(
                          label: Text(
                            eq,
                            style: TextStyle(
                              color: selected
                                  ? AppColors.onPrimaryFixed
                                  : AppColors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          selected: selected,
                          onSelected: (_) => setDialogState(() {
                            if (selected) {
                              equipment.remove(eq);
                            } else {
                              equipment.add(eq);
                            }
                          }),
                          selectedColor: AppColors.primaryContainer,
                          backgroundColor: selected
                              ? AppColors.primaryContainer.withValues(
                                  alpha: 0.15,
                                )
                              : AppColors.surfaceContainerLow,
                          side: BorderSide(
                            color: selected
                                ? AppColors.primaryContainer
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.2,
                                  ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildCounter(
                            'SEMANAS',
                            weeks,
                            () => setDialogState(() => weeks--),
                            () => setDialogState(() => weeks++),
                            min: 1,
                            max: 12,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: _buildCounter(
                            'DIAS/SEMANA',
                            daysPerWeek,
                            () => setDialogState(() => daysPerWeek--),
                            () => setDialogState(() => daysPerWeek++),
                            min: 1,
                            max: 6,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text(
                              'CANCELAR',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: equipment.isEmpty || isGenerating
                                ? null
                                : () async {
                                    setDialogState(() => isGenerating = true);
                                    final navigator = Navigator.of(ctx);
                                    final generator = AiProgramGenerator();
                                    final program = await generator
                                        .generateProgram(
                                          goal: goal,
                                          level: level,
                                          equipment: equipment,
                                          weeks: weeks,
                                          daysPerWeek: daysPerWeek,
                                        );
                                    if (program == null && ctx.mounted) {
                                      setDialogState(
                                        () => isGenerating = false,
                                      );
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Falha ao gerar programa. Tente novamente.',
                                          ),
                                          backgroundColor: Colors.redAccent,
                                        ),
                                      );
                                      return;
                                    }
                                    if (program != null && ctx.mounted) {
                                      // Save each week's workouts as sheets
                                      for (final week in program.weeks) {
                                        for (final ws in week.workouts) {
                                          final gymWs = ws as GymWorkoutSession;
                                          final exerciseList = gymWs
                                              .gymIntervals
                                              .where((gi) => gi.sets.isNotEmpty)
                                              .map((gi) {
                                                return GymWorkoutExercise(
                                                  exercise: GymExercise(
                                                    id: gi.exercise
                                                        .toLowerCase()
                                                        .replaceAll(' ', '_'),
                                                    name: gi.exercise,
                                                    muscleGroup: gi.muscleGroup,
                                                    equipment: gi.equipment,
                                                    difficulty: level,
                                                  ),
                                                  sets: gi.sets
                                                      .map(
                                                        (set) => GymSet(
                                                          reps: set.reps,
                                                          weight: set.weight,
                                                          isCompleted: false,
                                                        ),
                                                      )
                                                      .toList(),
                                                );
                                              })
                                              .toList();

                                          if (exerciseList.isEmpty) continue;
                                          final generatedRest = gymWs
                                              .gymIntervals
                                              .where(
                                                (interval) =>
                                                    interval.sets.isNotEmpty,
                                              )
                                              .map(
                                                (interval) =>
                                                    interval.restSec ??
                                                    interval.sets.first.restSec,
                                              )
                                              .fold<int>(
                                                60,
                                                (current, rest) =>
                                                    rest > current
                                                    ? rest
                                                    : current,
                                              );

                                          final sheet = GymWorkoutSheet(
                                            id: ID.unique(),
                                            name: '${ws.title} - ${week.focus}',
                                            exercises: exerciseList,
                                            restBetweenSets: generatedRest,
                                            restBetweenExercises: 120,
                                          );
                                          await GymRepository().addSheet(sheet);
                                        }
                                      }
                                      if (mounted) setState(() {});
                                      navigator.pop();
                                      if (ctx.mounted) {
                                        ScaffoldMessenger.of(ctx).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '${program.weeks.length} semana(s) de treino gerados com sucesso!',
                                            ),
                                            backgroundColor:
                                                AppColors.primaryContainer,
                                          ),
                                        );
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryContainer,
                              foregroundColor: AppColors.onPrimaryFixed,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: isGenerating
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'GERAR',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required T value,
    required List<T> items,
    required void Function(T?) onChanged,
  }) {
    return DropdownButtonFormField<T>(
      borderRadius: BorderRadius.circular(20),
      menuMaxHeight: 340,
      isExpanded: true,
      initialValue: value,
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text('$item')))
          .toList(),
      onChanged: onChanged,
      style: const TextStyle(
        color: AppColors.primary,
        fontFamily: 'Anybody',
        fontWeight: FontWeight.bold,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: AppColors.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
        border: OutlineInputBorder(
          borderSide: const BorderSide(color: AppColors.outlineVariant),
          borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
        ),
        fillColor: AppColors.surfaceContainerLow,
        filled: true,
      ),
    );
  }

  Widget _buildCounter(
    String label,
    int value,
    VoidCallback onDecrement,
    VoidCallback onIncrement, {
    required int min,
    required int max,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(
            Icons.remove,
            color: AppColors.primaryContainer,
            size: 20,
          ),
          onPressed: value > min ? onDecrement : null,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.primary,
              fontFamily: 'JetBrains Mono',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(
            Icons.add,
            color: AppColors.primaryContainer,
            size: 20,
          ),
          onPressed: value < max ? onIncrement : null,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }

  Widget _buildRestRow({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(
            Icons.remove_circle,
            color: AppColors.primaryContainer,
            size: 24,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: value > 15 ? () => onChanged(value - 15) : null,
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 48,
          child: Text(
            '${value}s',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(
            Icons.add_circle,
            color: AppColors.primaryContainer,
            size: 24,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: value < 300 ? () => onChanged(value + 15) : null,
        ),
      ],
    );
  }

  Future<void> _startWorkout(
    BuildContext context,
    GymWorkoutSheet sheet, {
    required bool isPreset,
  }) async {
    if (isPreset) {
      await GymRepository().importPresetSheet(sheet);
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => ActiveGymScreen(sheet: sheet)),
    );
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.surfaceContainer,
              child: Icon(
                Icons.fitness_center,
                color: AppColors.primaryContainer,
                size: 20,
              ),
            ),
            SizedBox(width: 16),
            Text(
              'STRIDE_GYM',
              style: TextStyle(
                fontFamily: 'Anybody',
                fontWeight: FontWeight.w900,
                fontSize: 24,
                color: AppColors.primaryContainer,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primaryContainer,
          labelColor: AppColors.primaryContainer,
          unselectedLabelColor: AppColors.onSurfaceVariant,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          tabs: const [
            Tab(text: 'TREINOS'),
            Tab(text: 'EXERCÍCIOS'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildTreinosTab(), _buildExerciciosTab()],
      ),
    );
  }

  Widget _buildTreinosTab() {
    final sheets = GymRepository().sheets;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const CreateFichaScreen(),
                      ),
                    );
                    _loadData();
                  },
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text(
                    'CRIAR TREINO',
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
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showGenerateProgramDialog(context),
                  icon: const Icon(Icons.auto_awesome, size: 20),
                  label: const Text(
                    'IA PROGRAMA',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.surfaceContainer,
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: AppColors.primaryContainer),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          if (sheets.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.1),
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.fitness_center_outlined,
                    color: AppColors.outlineVariant,
                    size: 64,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Nenhum treino cadastrado',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Anybody',
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Crie seu primeiro treino tocando no botão acima!',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sheets.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final sheet = sheets[index];
                final totalSets = sheet.exercises.fold(
                  0,
                  (sum, e) => sum + e.sets.length,
                );

                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.outlineVariant.withValues(alpha: 0.2),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _showWorkoutPreview(
                          context,
                          sheet,
                          isPreset: false,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      sheet.name.toUpperCase(),
                                      style: const TextStyle(
                                        fontFamily: 'Anybody',
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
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
                                          builder: (context) =>
                                              CreateFichaScreen(
                                                sheetToEdit: sheet,
                                              ),
                                        ),
                                      );
                                      _loadData();
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.redAccent,
                                      size: 22,
                                    ),
                                    onPressed: () =>
                                        _confirmDeleteSheet(context, sheet),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${sheet.exercises.length} Exercícios • $totalSets Séries no Total',
                                style: const TextStyle(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: sheet.exercises.map((e) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceContainerHigh,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      e.exercise.name,
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _formatLastCompleted(sheet.lastCompleted),
                                    style: const TextStyle(
                                      color: AppColors.onSurfaceVariant,
                                      fontSize: 12,
                                      fontFamily: 'JetBrains Mono',
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryContainer,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.play_arrow_rounded,
                                          color: AppColors.onPrimaryFixed,
                                          size: 18,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'INICIAR',
                                          style: TextStyle(
                                            color: AppColors.onPrimaryFixed,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildExerciciosTab() {
    return const ExerciseLibraryView();
  }
}
