import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/gym_workout.dart';
import '../../repositories/gym_repository.dart';
import 'exercise_library_screen.dart';
import 'widgets/exercise_detail_dialog.dart';

class CreateFichaScreen extends StatefulWidget {
  final GymWorkoutSheet? sheetToEdit;
  const CreateFichaScreen({super.key, this.sheetToEdit});

  @override
  State<CreateFichaScreen> createState() => _CreateFichaScreenState();
}

class _CreateFichaScreenState extends State<CreateFichaScreen> {
  final _nameController = TextEditingController();
  final List<GymWorkoutExercise> _exercises = [];
  int _restBetweenSets = 60;
  int _restBetweenExercises = 120;

  static const List<String> _nameSuggestions = [
    'Treino A - Peito & Tríceps',
    'Treino B - Costas & Bíceps',
    'Treino C - Pernas & Panturrilha',
    'Treino D - Ombros & Trapézio',
    'Push (Empurrar)',
    'Pull (Puxar)',
    'Legs (Pernas)',
    'Full Body',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.sheetToEdit != null) {
      _nameController.text = widget.sheetToEdit!.name;
      _restBetweenSets = widget.sheetToEdit!.restBetweenSets;
      _restBetweenExercises = widget.sheetToEdit!.restBetweenExercises;
      for (var ex in widget.sheetToEdit!.exercises) {
        final copiedSets = ex.sets
            .map((s) => GymSet(reps: s.reps, weight: s.weight))
            .toList();
        _exercises.add(
          GymWorkoutExercise(exercise: ex.exercise, sets: copiedSets),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _addExercise() async {
    final List<GymExercise>? selected = await Navigator.of(context)
        .push<List<GymExercise>>(
          MaterialPageRoute(
            builder: (context) => const ExerciseLibraryScreen(selectMode: true),
          ),
        );

    if (selected != null && selected.isNotEmpty) {
      setState(() {
        for (final item in selected) {
          // Requirement: Each added exercise starts with 3 sets, but WITHOUT pre-filled weight or reps (0 reps, 0.0 kg)
          _exercises.add(
            GymWorkoutExercise(
              exercise: item,
              sets: [
                GymSet(reps: 0, weight: 0.0),
                GymSet(reps: 0, weight: 0.0),
                GymSet(reps: 0, weight: 0.0),
              ],
            ),
          );
        }
      });
    }
  }

  void _confirmDeleteExercise(int exIdx) {
    final exName = _exercises[exIdx].exercise.name;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Remover Exercício',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Deseja remover "$exName" da ficha?',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _exercises.removeAt(exIdx);
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.withValues(alpha: 0.2),
              foregroundColor: Colors.redAccent,
              elevation: 0,
            ),
            child: const Text(
              'REMOVER',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _addSet(int exerciseIndex) {
    setState(() {
      final sets = _exercises[exerciseIndex].sets;
      if (sets.isNotEmpty) {
        final last = sets.last;
        sets.add(GymSet(reps: last.reps, weight: last.weight));
      } else {
        sets.add(GymSet(reps: 0, weight: 0.0));
      }
    });
  }

  void _confirmDeleteSet(int exerciseIndex, int setIndex) {
    if (_exercises[exerciseIndex].sets.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('O exercício deve conter pelo menos 1 série.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _exercises[exerciseIndex].sets.removeAt(setIndex);
    });
  }

  int get _totalSets =>
      _exercises.fold(0, (sum, item) => sum + item.sets.length);

  int get _estimatedDurationMinutes {
    if (_exercises.isEmpty || _totalSets == 0) return 0;
    final executionSeconds = _totalSets * 45;
    final restSetsSeconds =
        (_totalSets - _exercises.length).clamp(0, 9999) * _restBetweenSets;
    final restExercisesSeconds =
        (_exercises.length - 1).clamp(0, 9999) * _restBetweenExercises;
    return ((executionSeconds + restSetsSeconds + restExercisesSeconds) / 60)
        .ceil();
  }

  Future<void> _saveFicha() async {
    final sheet = GymWorkoutSheet(
      id:
          widget.sheetToEdit?.id ??
          'sh_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      exercises: _exercises,
      lastCompleted: widget.sheetToEdit?.lastCompleted,
      restBetweenSets: _restBetweenSets,
      restBetweenExercises: _restBetweenExercises,
    );

    if (widget.sheetToEdit != null) {
      await GymRepository().updateSheet(sheet);
    } else {
      await GymRepository().addSheet(sheet);
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Color _getMuscleGroupColor(String group) {
    switch (group.toLowerCase()) {
      case 'peito':
        return const Color(0xFF38BDF8); // sky blue
      case 'costas':
        return const Color(0xFF34D399); // emerald
      case 'pernas':
        return const Color(0xFFA78BFA); // purple
      case 'ombros':
        return const Color(0xFFFBBF24); // amber
      case 'bíceps':
      case 'biceps':
        return const Color(0xFFF472B6); // pink
      case 'tríceps':
      case 'triceps':
        return const Color(0xFFFB923C); // orange
      case 'abdômen':
      case 'abdomen':
        return const Color(0xFF2DD4BF); // teal
      default:
        return AppColors.primaryContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isValid =
        _nameController.text.trim().isNotEmpty && _exercises.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: Text(
          widget.sheetToEdit != null ? 'EDITAR FICHA' : 'NOVA FICHA',
          style: const TextStyle(
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
            letterSpacing: 0.8,
          ),
        ),
        actions: [
          if (isValid)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: _saveFicha,
                icon: const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: AppColors.primaryContainer,
                ),
                label: const Text(
                  'SALVAR',
                  style: TextStyle(
                    color: AppColors.primaryContainer,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Anybody',
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Info Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _nameController,
                          onChanged: (_) => setState(() {}),
                          textCapitalization: TextCapitalization.sentences,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontFamily: 'Anybody',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: InputDecoration(
                            labelText: 'NOME DA FICHA',
                            hintText: 'Ex: Treino A - Peito & Tríceps',
                            prefixIcon: const Icon(
                              Icons.fitness_center_rounded,
                              color: AppColors.primaryContainer,
                              size: 22,
                            ),
                            suffixIcon: _nameController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.clear,
                                      color: AppColors.onSurfaceVariant,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      _nameController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            labelStyle: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: const BorderSide(
                                color: AppColors.primaryContainer,
                                width: 1.8,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: AppColors.outlineVariant.withValues(
                                  alpha: 0.3,
                                ),
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: AppColors.surfaceContainer,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Suggestions Chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _nameSuggestions.map((suggestion) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ActionChip(
                                  label: Text(suggestion),
                                  labelStyle: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  backgroundColor: AppColors.surfaceContainer,
                                  side: BorderSide(
                                    color: AppColors.outlineVariant.withValues(
                                      alpha: 0.2,
                                    ),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _nameController.text = suggestion;
                                    });
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        // Stats Summary Row
                        if (_exercises.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primaryContainer.withValues(
                                  alpha: 0.15,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildStatPill(
                                  icon: Icons.fitness_center_rounded,
                                  label: '${_exercises.length} Exercícios',
                                ),
                                Container(
                                  width: 1,
                                  height: 16,
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                                _buildStatPill(
                                  icon: Icons.repeat_rounded,
                                  label: '$_totalSets Séries',
                                ),
                                Container(
                                  width: 1,
                                  height: 16,
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                                _buildStatPill(
                                  icon: Icons.timer_outlined,
                                  label: '~$_estimatedDurationMinutes min',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Section Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'EXERCÍCIOS DA FICHA',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Anybody',
                                  color: AppColors.primary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            if (_exercises.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer.withValues(
                                    alpha: 0.2,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.primaryContainer
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  '${_exercises.length}',
                                  style: const TextStyle(
                                    color: AppColors.primaryContainer,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_exercises.isNotEmpty)
                        const Row(
                          children: [
                            Icon(
                              Icons.drag_indicator,
                              size: 14,
                              color: AppColors.onSurfaceVariant,
                            ),
                            SizedBox(width: 2),
                            Text(
                              'Arraste para reordenar',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Exercise List or Empty State
                  if (_exercises.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 40,
                        horizontal: 20,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.15,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer.withValues(
                                alpha: 0.12,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.fitness_center_rounded,
                              color: AppColors.primaryContainer,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Nenhum exercício adicionado ainda',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Anybody',
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Selecione exercícios da biblioteca para configurar séries e cargas.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton.icon(
                            onPressed: _addExercise,
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: const Text(
                              'ADICIONAR EXERCÍCIOS',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryContainer,
                              foregroundColor: AppColors.onPrimaryFixed,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _exercises.length,
                      onReorderItem: (oldIndex, newIndex) {
                        setState(() {
                          final item = _exercises.removeAt(oldIndex);
                          _exercises.insert(newIndex, item);
                        });
                      },
                      itemBuilder: (context, exIdx) {
                        final ex = _exercises[exIdx];
                        final muscleColor = _getMuscleGroupColor(
                          ex.exercise.muscleGroup,
                        );

                        return Card(
                          key: ValueKey('${ex.exercise.id}_$exIdx'),
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          color: AppColors.surfaceContainer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: AppColors.outlineVariant.withValues(
                                alpha: 0.18,
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Exercise Card Header
                                Row(
                                  children: [
                                    ReorderableDragStartListener(
                                      index: exIdx,
                                      child: const Padding(
                                        padding: EdgeInsets.only(right: 8),
                                        child: Icon(
                                          Icons.drag_indicator_rounded,
                                          color: AppColors.outlineVariant,
                                          size: 26,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 28,
                                      height: 28,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceContainerHigh,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: AppColors.outlineVariant
                                              .withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Text(
                                        '#${exIdx + 1}',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Anybody',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            ex.exercise.name,
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.bold,
                                              fontFamily: 'Anybody',
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: muscleColor.withValues(
                                                    alpha: 0.15,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  ex.exercise.muscleGroup
                                                      .toUpperCase(),
                                                  style: TextStyle(
                                                    color: muscleColor,
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.bold,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                '${ex.sets.length} séries',
                                                style: TextStyle(
                                                  color: AppColors
                                                      .onSurfaceVariant
                                                      .withValues(alpha: 0.75),
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Info Button with comfortable touch target
                                    IconButton(
                                      icon: const Icon(
                                        Icons.info_outline,
                                        color: AppColors.primaryContainer,
                                        size: 22,
                                      ),
                                      tooltip: 'Detalhes do exercício',
                                      onPressed: () => showExerciseDetailSheet(
                                        context,
                                        ex.exercise,
                                      ),
                                    ),

                                    // Delete Exercise Button (comfortable 38x38 button)
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Colors.redAccent.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Colors.redAccent,
                                          size: 20,
                                        ),
                                        tooltip: 'Remover exercício',
                                        onPressed: () =>
                                            _confirmDeleteExercise(exIdx),
                                      ),
                                    ),
                                  ],
                                ),

                                const Divider(
                                  height: 20,
                                  color: AppColors.outlineVariant,
                                ),

                                // Sets Table Header
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 36,
                                        child: Text(
                                          'SÉRIE',
                                          style: TextStyle(
                                            color: AppColors.onSurfaceVariant,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Center(
                                          child: Text(
                                            'REPETIÇÕES',
                                            style: TextStyle(
                                              color: AppColors.onSurfaceVariant,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Center(
                                          child: Text(
                                            'CARGA (KG)',
                                            style: TextStyle(
                                              color: AppColors.onSurfaceVariant,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 44,
                                        child: Center(
                                          child: Text(
                                            'AÇÕES',
                                            style: TextStyle(
                                              color: AppColors.onSurfaceVariant,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),

                                // Sets Rows with generous touch targets
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: ex.sets.length,
                                  itemBuilder: (context, setIdx) {
                                    final setItem = ex.sets[setIdx];
                                    final isRepsUnfilled = setItem.reps <= 0;
                                    final isWeightUnfilled =
                                        setItem.weight <= 0.0;

                                    return Container(
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 3.5,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceContainerLow,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color:
                                              (isRepsUnfilled &&
                                                  isWeightUnfilled)
                                              ? AppColors.outlineVariant
                                                    .withValues(alpha: 0.25)
                                              : AppColors.outlineVariant
                                                    .withValues(alpha: 0.12),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          // Set Badge
                                          SizedBox(
                                            width: 30,
                                            child: Container(
                                              width: 26,
                                              height: 26,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: AppColors
                                                    .surfaceContainerHigh,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Text(
                                                '${setIdx + 1}',
                                                style: const TextStyle(
                                                  color: AppColors.primary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  fontFamily: 'Anybody',
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Reps Stepper (Touch area enhanced)
                                          Expanded(
                                            child: _buildStepper(
                                              valueText: isRepsUnfilled
                                                  ? '--'
                                                  : '${setItem.reps}',
                                              isUnfilled: isRepsUnfilled,
                                              onDecrement: () {
                                                if (setItem.reps > 0) {
                                                  setState(() {
                                                    setItem.reps--;
                                                  });
                                                }
                                              },
                                              onIncrement: () {
                                                setState(() {
                                                  // If starting from 0, jump to 10 reps as natural starting point
                                                  setItem.reps = isRepsUnfilled
                                                      ? 10
                                                      : setItem.reps + 1;
                                                });
                                              },
                                              onTapEdit: () => _editValueDialog(
                                                title: 'Repetições',
                                                initialValue: isRepsUnfilled
                                                    ? ''
                                                    : '${setItem.reps}',
                                                isDecimal: false,
                                                onSave: (val) {
                                                  final num = int.tryParse(val);
                                                  setState(() {
                                                    setItem.reps =
                                                        (num != null &&
                                                            num >= 0)
                                                        ? num
                                                        : 0;
                                                  });
                                                },
                                              ),
                                            ),
                                          ),

                                          const SizedBox(width: 8),

                                          // Weight Stepper (Touch area enhanced)
                                          Expanded(
                                            child: _buildStepper(
                                              valueText: isWeightUnfilled
                                                  ? '--'
                                                  : (setItem.weight % 1 == 0
                                                        ? '${setItem.weight.toInt()}'
                                                        : setItem.weight
                                                              .toStringAsFixed(
                                                                1,
                                                              )),
                                              isUnfilled: isWeightUnfilled,
                                              onDecrement: () {
                                                if (setItem.weight > 0) {
                                                  setState(() {
                                                    final step =
                                                        setItem.weight <= 20
                                                        ? 1.0
                                                        : 2.5;
                                                    setItem.weight =
                                                        (setItem.weight - step)
                                                            .clamp(0.0, 999.0);
                                                  });
                                                }
                                              },
                                              onIncrement: () {
                                                setState(() {
                                                  // If starting from 0, jump to 5.0 as natural starting point
                                                  if (isWeightUnfilled) {
                                                    setItem.weight = 5.0;
                                                  } else {
                                                    final step =
                                                        setItem.weight < 20
                                                        ? 1.0
                                                        : 2.5;
                                                    setItem.weight += step;
                                                  }
                                                });
                                              },
                                              onTapEdit: () => _editValueDialog(
                                                title: 'Carga (kg)',
                                                initialValue: isWeightUnfilled
                                                    ? ''
                                                    : (setItem.weight % 1 == 0
                                                          ? '${setItem.weight.toInt()}'
                                                          : setItem.weight
                                                                .toStringAsFixed(
                                                                  1,
                                                                )),
                                                isDecimal: true,
                                                onSave: (val) {
                                                  final num = double.tryParse(
                                                    val.replaceAll(',', '.'),
                                                  );
                                                  setState(() {
                                                    setItem.weight =
                                                        (num != null &&
                                                            num >= 0)
                                                        ? num
                                                        : 0.0;
                                                  });
                                                },
                                              ),
                                            ),
                                          ),

                                          const SizedBox(width: 6),

                                          // Action: Delete Set Button (comfortable 36x36 touch target)
                                          SizedBox(
                                            width: 44,
                                            child: Align(
                                              alignment: Alignment.centerRight,
                                              child: Material(
                                                color: Colors.redAccent
                                                    .withValues(alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: InkWell(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  onTap: () =>
                                                      _confirmDeleteSet(
                                                        exIdx,
                                                        setIdx,
                                                      ),
                                                  child: const Padding(
                                                    padding: EdgeInsets.all(8),
                                                    child: Icon(
                                                      Icons
                                                          .delete_outline_rounded,
                                                      size: 18,
                                                      color: Colors.redAccent,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),

                                const SizedBox(height: 12),

                                // Generous, Inviting "ADICIONAR SÉRIE" Button
                                SizedBox(
                                  width: double.infinity,
                                  height: 44,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _addSet(exIdx),
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 20,
                                    ),
                                    label: const Text(
                                      'ADICIONAR NOVA SÉRIE',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor:
                                          AppColors.primaryContainer,
                                      backgroundColor: AppColors
                                          .primaryContainer
                                          .withValues(alpha: 0.05),
                                      side: BorderSide(
                                        color: AppColors.primaryContainer
                                            .withValues(alpha: 0.5),
                                        width: 1.2,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                  const SizedBox(height: 20),

                  // Rest Settings Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              color: AppColors.primaryContainer,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'INTERVALOS DE DESCANSO',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Anybody',
                                  color: AppColors.primary,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Rest between sets
                        _buildRestSection(
                          label: 'DESCANSO ENTRE SÉRIES',
                          value: _restBetweenSets,
                          presetSeconds: [30, 45, 60, 90, 120],
                          onChanged: (v) =>
                              setState(() => _restBetweenSets = v),
                        ),

                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Divider(
                            color: AppColors.outlineVariant,
                            height: 1,
                          ),
                        ),

                        // Rest between exercises
                        _buildRestSection(
                          label: 'DESCANSO ENTRE EXERCÍCIOS',
                          value: _restBetweenExercises,
                          presetSeconds: [60, 90, 120, 150, 180],
                          onChanged: (v) =>
                              setState(() => _restBetweenExercises = v),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Bottom Fixed Action Bar
          Container(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 12,
              bottom: MediaQuery.of(context).padding.bottom + 12,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              border: Border(
                top: BorderSide(
                  color: AppColors.outlineVariant.withValues(alpha: 0.2),
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  offset: const Offset(0, -4),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: _addExercise,
                    icon: const Icon(Icons.library_add_outlined, size: 20),
                    label: const Text(
                      'EXERCÍCIOS',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.outlineVariant),
                      minimumSize: const Size(0, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: isValid ? _saveFicha : null,
                    icon: const Icon(Icons.check_circle_rounded, size: 22),
                    label: Text(
                      widget.sheetToEdit != null
                          ? 'SALVAR ALTERAÇÕES'
                          : 'SALVAR FICHA',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        letterSpacing: 0.5,
                        fontFamily: 'Anybody',
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryContainer,
                      foregroundColor: AppColors.onPrimaryFixed,
                      disabledBackgroundColor: AppColors.surfaceContainer,
                      disabledForegroundColor: AppColors.onSurfaceVariant
                          .withValues(alpha: 0.4),
                      minimumSize: const Size(0, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatPill({required IconData icon, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.primaryContainer),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildStepper({
    required String valueText,
    required bool isUnfilled,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
    required VoidCallback onTapEdit,
  }) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isUnfilled
              ? AppColors.outlineVariant.withValues(alpha: 0.4)
              : AppColors.primaryContainer.withValues(alpha: 0.35),
          width: isUnfilled ? 1.0 : 1.2,
        ),
      ),
      child: Row(
        children: [
          // Decrement Touch Target
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onDecrement,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(10),
              ),
              child: const SizedBox(
                width: 32,
                height: 38,
                child: Icon(
                  Icons.remove_rounded,
                  size: 18,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ),

          // Central Value Tap Target
          Expanded(
            child: InkWell(
              onTap: onTapEdit,
              child: Center(
                child: Text(
                  valueText,
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: isUnfilled
                        ? AppColors.onSurfaceVariant.withValues(alpha: 0.5)
                        : AppColors.primary,
                  ),
                ),
              ),
            ),
          ),

          // Increment Touch Target
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onIncrement,
              borderRadius: const BorderRadius.horizontal(
                right: Radius.circular(10),
              ),
              child: const SizedBox(
                width: 32,
                height: 38,
                child: Icon(
                  Icons.add_rounded,
                  size: 18,
                  color: AppColors.primaryContainer,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestSection({
    required String label,
    required int value,
    required List<int> presetSeconds,
    required ValueChanged<int> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.remove_circle_outline,
                    color: AppColors.outlineVariant,
                    size: 22,
                  ),
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  onPressed: value > 15 ? () => onChanged(value - 15) : null,
                ),
                InkWell(
                  onTap: () => _editValueDialog(
                    title: label,
                    initialValue: '$value',
                    isDecimal: false,
                    suffixText: 's',
                    onSave: (val) {
                      final s = int.tryParse(val);
                      if (s != null && s >= 5 && s <= 600) {
                        onChanged(s);
                      }
                    },
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${value}s',
                          style: const TextStyle(
                            fontFamily: 'JetBrains Mono',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryContainer,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.edit_outlined,
                          size: 13,
                          color: AppColors.outlineVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primaryContainer,
                    size: 22,
                  ),
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  onPressed: value < 600 ? () => onChanged(value + 15) : null,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: presetSeconds.map((sec) {
              final isSelected = value == sec;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text('${sec}s'),
                  selected: isSelected,
                  onSelected: (_) => onChanged(sec),
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'JetBrains Mono',
                    color: isSelected
                        ? AppColors.onPrimaryFixed
                        : AppColors.onSurfaceVariant,
                  ),
                  backgroundColor: AppColors.surfaceContainer,
                  selectedColor: AppColors.primaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSelected
                          ? AppColors.primaryContainer
                          : AppColors.outlineVariant.withValues(alpha: 0.2),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  void _editValueDialog({
    required String title,
    required String initialValue,
    required bool isDecimal,
    String? suffixText,
    required ValueChanged<String> onSave,
  }) {
    final controller = TextEditingController(text: initialValue);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.numberWithOptions(decimal: isDecimal),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
          decoration: InputDecoration(
            hintText: '0',
            suffixText: suffixText,
            suffixStyle: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 16,
              color: AppColors.onSurfaceVariant,
            ),
            hintStyle: TextStyle(
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            filled: true,
            fillColor: AppColors.surfaceContainer,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primaryContainer,
                width: 2,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onSave(controller.text.trim());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
            ),
            child: const Text(
              'CONFIRMAR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
