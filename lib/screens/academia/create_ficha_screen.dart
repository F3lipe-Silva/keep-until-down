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

  @override
  void initState() {
    super.initState();
    if (widget.sheetToEdit != null) {
      _nameController.text = widget.sheetToEdit!.name;
      _restBetweenSets = widget.sheetToEdit!.restBetweenSets;
      _restBetweenExercises = widget.sheetToEdit!.restBetweenExercises;
      // Make a deep copy of exercises/sets so changes aren't saved until user taps Save
      for (var ex in widget.sheetToEdit!.exercises) {
        final copiedSets = ex.sets.map((s) => GymSet(reps: s.reps, weight: s.weight)).toList();
        _exercises.add(GymWorkoutExercise(exercise: ex.exercise, sets: copiedSets));
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _addExercise() async {
    final GymExercise? selected = await Navigator.of(context).push<GymExercise>(
      MaterialPageRoute(builder: (context) => const ExerciseLibraryScreen(selectMode: true)),
    );

    if (selected != null) {
      setState(() {
        // Add exercise with a default single set: 10 reps, 10kg
        _exercises.add(GymWorkoutExercise(
          exercise: selected,
          sets: [GymSet(reps: 10, weight: 10.0)],
        ));
      });
    }
  }

  void _confirmDeleteExercise(int exIdx) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Remover Exercício',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody', fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Deseja remover "${_exercises[exIdx].exercise.name}" da ficha?',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _exercises.removeAt(exIdx);
              });
            },
            child: const Text('REMOVER', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _addSet(int exerciseIndex) {
    setState(() {
      final sets = _exercises[exerciseIndex].sets;
      // Duplicate last set or use default
      if (sets.isNotEmpty) {
        final last = sets.last;
        sets.add(GymSet(reps: last.reps, weight: last.weight));
      } else {
        sets.add(GymSet(reps: 10, weight: 10.0));
      }
    });
  }

  void _confirmDeleteSet(int exerciseIndex, int setIndex) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Remover Série',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody', fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Deseja remover esta série?',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _removeSet(exerciseIndex, setIndex);
            },
            child: const Text('REMOVER', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _removeSet(int exerciseIndex, int setIndex) {
    setState(() {
      _exercises[exerciseIndex].sets.removeAt(setIndex);
      // If no sets left, optionally remove exercise or keep empty
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isValid = _nameController.text.trim().isNotEmpty && _exercises.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: Text(
          widget.sheetToEdit != null ? 'EDITAR FICHA' : 'NOVA FICHA',
          style: const TextStyle(fontFamily: 'Anybody', fontWeight: FontWeight.bold, color: AppColors.primary),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nameController,
                    onChanged: (_) => setState(() {}),
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(color: AppColors.primary, fontFamily: 'Anybody', fontSize: 18),
                    decoration: InputDecoration(
                      labelText: 'NOME DA FICHA',
                      hintText: 'Ex: Treino A - Peito & Tríceps',
                      labelStyle: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: AppColors.primaryContainer, width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: AppColors.outlineVariant, width: 1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceContainerLow,
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('EXERCÍCIOS DA FICHA', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Anybody', color: AppColors.primary)),
                      if (_exercises.isNotEmpty)
                        const Text('(Arraste para reordenar)', style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_exercises.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.1)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.fitness_center, color: AppColors.outlineVariant, size: 40),
                          SizedBox(height: 12),
                          Text('Nenhum exercício adicionado ainda.', style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13)),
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
                        return Card(
                          key: ValueKey('${ex.exercise.id}_$exIdx'),
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          color: AppColors.surfaceContainer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.15)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Exercise Header
                                Row(
                                  children: [
                                    ReorderableDragStartListener(
                                      index: exIdx,
                                      child: const Padding(
                                        padding: EdgeInsets.only(right: 8),
                                        child: Icon(Icons.drag_handle, color: AppColors.outlineVariant, size: 24),
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            ex.exercise.name.toUpperCase(),
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              fontFamily: 'Anybody',
                                            ),
                                          ),
                                          Text(
                                            ex.exercise.muscleGroup.toUpperCase(),
                                            style: const TextStyle(
                                              color: AppColors.primaryContainer,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.info_outline, color: AppColors.primaryContainer, size: 22),
                                      onPressed: () => showExerciseDetailSheet(context, ex.exercise),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
                                      onPressed: () => _confirmDeleteExercise(exIdx),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24, color: AppColors.outlineVariant),

                                // Sets List
                                if (ex.sets.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: Text('Nenhuma série adicionada.', style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12)),
                                  )
                                else
                                  ListView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: ex.sets.length,
                                    itemBuilder: (context, setIdx) {
                                      final setItem = ex.sets[setIdx];
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                        child: Row(
                                          children: [
                                            Text(
                                              'SÉRIE ${setIdx + 1}',
                                              style: const TextStyle(
                                                color: AppColors.onSurfaceVariant,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const Spacer(),
                                            // Reps Field
                                            _buildNumericInput(
                                              label: 'REPS',
                                              initialValue: setItem.reps.toString(),
                                              onChanged: (val) {
                                                final num = int.tryParse(val) ?? 0;
                                                setItem.reps = num;
                                              },
                                            ),
                                            const SizedBox(width: 8),
                                            // Weight Field
                                            _buildNumericInput(
                                              label: 'PESO (KG)',
                                              initialValue: setItem.weight.toStringAsFixed(1),
                                              onChanged: (val) {
                                                final num = double.tryParse(val) ?? 0.0;
                                                setItem.weight = num;
                                              },
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              icon: const Icon(Icons.close, color: Colors.redAccent, size: 18),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () => _confirmDeleteSet(exIdx, setIdx),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                const SizedBox(height: 12),
                                // Add Set Button
                                OutlinedButton.icon(
                                  onPressed: () => _addSet(exIdx),
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text('ADICIONAR SÉRIE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primaryContainer,
                                    side: const BorderSide(color: AppColors.primaryContainer, width: 1),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                  // Rest Settings
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.15)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DESCANSO',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'Anybody', color: AppColors.primary),
                        ),
                        const SizedBox(height: 12),
                        _buildRestRow(
                          label: 'ENTRE SÉRIES',
                          value: _restBetweenSets,
                          onChanged: (v) => setState(() => _restBetweenSets = v),
                        ),
                        const SizedBox(height: 12),
                        _buildRestRow(
                          label: 'ENTRE EXERCÍCIOS',
                          value: _restBetweenExercises,
                          onChanged: (v) => setState(() => _restBetweenExercises = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Action Buttons
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  onPressed: _addExercise,
                  icon: const Icon(Icons.fitness_center, size: 20),
                  label: const Text('ADICIONAR EXERCÍCIO', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: isValid
                      ? () async {
                          final sheet = GymWorkoutSheet(
                            id: widget.sheetToEdit?.id ?? 'sh_${DateTime.now().millisecondsSinceEpoch}',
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

                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryFixed,
                    disabledBackgroundColor: AppColors.surfaceContainerHigh,
                    disabledForegroundColor: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(
                    widget.sheetToEdit != null ? 'SALVAR ALTERAÇÕES' : 'SALVAR FICHA',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
            style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.remove_circle, color: AppColors.primaryContainer, size: 24),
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
          icon: const Icon(Icons.add_circle, color: AppColors.primaryContainer, size: 24),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: value < 300 ? () => onChanged(value + 15) : null,
        ),
      ],
    );
  }

  Widget _buildNumericInput({
    required String label,
    required String initialValue,
    required Function(String) onChanged,
  }) {
    return SizedBox(
      width: 70,
      height: 38,
      child: TextFormField(
        initialValue: initialValue,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: onChanged,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 8, fontWeight: FontWeight.bold),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 4),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: AppColors.primaryContainer, width: 1.5),
            borderRadius: BorderRadius.circular(6),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: AppColors.outlineVariant, width: 1),
            borderRadius: BorderRadius.circular(6),
          ),
          filled: true,
          fillColor: AppColors.surfaceContainerLow,
        ),
      ),
    );
  }
}
