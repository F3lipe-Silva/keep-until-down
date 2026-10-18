import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/gym_repository.dart';
import '../../../models/gym_workout.dart';
import 'exercise_detail_dialog.dart';
import 'exercise_media.dart';

class ExerciseLibraryView extends StatefulWidget {
  final bool selectMode;
  const ExerciseLibraryView({super.key, this.selectMode = false});

  @override
  State<ExerciseLibraryView> createState() => _ExerciseLibraryViewState();
}

class _ExerciseLibraryViewState extends State<ExerciseLibraryView> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _muscleGroups = [
    'Todos',
    'Peito',
    'Costas',
    'Pernas',
    'Ombros',
    'Bíceps',
    'Tríceps',
    'Abdômen',
  ];
  String _selectedGroup = 'Todos';
  String _selectedType = 'Todos';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddExerciseDialog() {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    String type = 'gym';
    String group = 'Peito';
    String equipment = 'Nenhum';
    String difficulty = 'Iniciante';

    final equipmentOptions = [
      'Nenhum',
      'Peso Corporal',
      'Barra',
      'Halteres',
      'Polia',
      'Máquina',
      'Barra Fixa',
      'Barras Paralelas',
      'Banco',
      'Kettlebell',
      'Corda',
      'Elástico',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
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
                      color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'NOVO EXERCÍCIO',
                      style: TextStyle(
                        fontFamily: 'Anybody',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.onSurfaceVariant,
                      ),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Nome do Exercício',
                    labelStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                  style: const TextStyle(color: AppColors.primary),
                ),
                const SizedBox(height: 16),
                const Text(
                  'TIPO',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryContainer,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['gym', 'calisthenics'].map((t) {
                    final isSelected = type == t;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(t == 'gym' ? 'Musculação' : 'Calistenia'),
                        labelStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.onPrimaryFixed
                              : AppColors.onSurfaceVariant,
                        ),
                        selected: isSelected,
                        onSelected: (_) => setDialogState(() => type = t),
                        backgroundColor: AppColors.surfaceContainer,
                        selectedColor: AppColors.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryContainer
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'GRUPO MUSCULAR',
                            style: TextStyle(
                              fontFamily: 'Anybody',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryContainer,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            borderRadius: BorderRadius.circular(20),
                            menuMaxHeight: 340,
                            initialValue: group,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceContainer,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            dropdownColor: AppColors.surfaceContainerHigh,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                            items: _muscleGroups
                                .where((g) => g != 'Todos')
                                .map(
                                  (g) => DropdownMenuItem(
                                    value: g,
                                    child: Text(g),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => group = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'EQUIPAMENTO',
                            style: TextStyle(
                              fontFamily: 'Anybody',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryContainer,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            borderRadius: BorderRadius.circular(20),
                            menuMaxHeight: 340,
                            initialValue: equipment,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceContainer,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            dropdownColor: AppColors.surfaceContainerHigh,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                            items: equipmentOptions
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(e),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => equipment = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'DIFICULDADE',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryContainer,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['Iniciante', 'Intermediário', 'Avançado'].map((d) {
                    final isSelected = difficulty == d;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(d),
                        labelStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.onPrimaryFixed
                              : AppColors.onSurfaceVariant,
                        ),
                        selected: isSelected,
                        onSelected: (_) => setDialogState(() => difficulty = d),
                        backgroundColor: AppColors.surfaceContainer,
                        selectedColor: AppColors.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryContainer
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Descrição (opcional)',
                    labelStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                  style: const TextStyle(color: AppColors.primary),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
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
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isNotEmpty) {
                            final newExercise = GymExercise(
                              id: 'cust_${DateTime.now().millisecondsSinceEpoch}',
                              name: name,
                              muscleGroup: group,
                              type: type,
                              equipment: equipment,
                              difficulty: difficulty,
                              description: descriptionController.text.trim(),
                              isCustom: true,
                            );
                            await GymRepository().addCustomExercise(
                              newExercise,
                            );
                            if (context.mounted) {
                              Navigator.pop(context);
                              setState(() {});
                            }
                          }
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
                          'CRIAR',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEditExerciseDialog(GymExercise exercise) {
    final nameController = TextEditingController(text: exercise.name);
    final descriptionController = TextEditingController(
      text: exercise.description ?? '',
    );
    String type = exercise.type;
    String group = exercise.muscleGroup;
    String equipment = exercise.equipment;
    String difficulty = exercise.difficulty;

    final equipmentOptions = [
      'Nenhum',
      'Peso Corporal',
      'Barra',
      'Halteres',
      'Polia',
      'Máquina',
      'Barra Fixa',
      'Barras Paralelas',
      'Banco',
      'Kettlebell',
      'Corda',
      'Elástico',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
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
                      color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'EDITAR EXERCÍCIO',
                      style: TextStyle(
                        fontFamily: 'Anybody',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.onSurfaceVariant,
                      ),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Nome do Exercício',
                    labelStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                  style: const TextStyle(color: AppColors.primary),
                ),
                const SizedBox(height: 16),
                const Text(
                  'TIPO',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryContainer,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['gym', 'calisthenics'].map((t) {
                    final isSelected = type == t;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(t == 'gym' ? 'Musculação' : 'Calistenia'),
                        labelStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.onPrimaryFixed
                              : AppColors.onSurfaceVariant,
                        ),
                        selected: isSelected,
                        onSelected: (_) => setDialogState(() => type = t),
                        backgroundColor: AppColors.surfaceContainer,
                        selectedColor: AppColors.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryContainer
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'GRUPO MUSCULAR',
                            style: TextStyle(
                              fontFamily: 'Anybody',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryContainer,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            borderRadius: BorderRadius.circular(20),
                            menuMaxHeight: 340,
                            initialValue: group,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceContainer,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            dropdownColor: AppColors.surfaceContainerHigh,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                            items: _muscleGroups
                                .where((g) => g != 'Todos')
                                .map(
                                  (g) => DropdownMenuItem(
                                    value: g,
                                    child: Text(g),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => group = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'EQUIPAMENTO',
                            style: TextStyle(
                              fontFamily: 'Anybody',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryContainer,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            borderRadius: BorderRadius.circular(20),
                            menuMaxHeight: 340,
                            initialValue: equipment,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.surfaceContainer,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                            ),
                            dropdownColor: AppColors.surfaceContainerHigh,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                            items: equipmentOptions
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(e),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => equipment = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'DIFICULDADE',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryContainer,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['Iniciante', 'Intermediário', 'Avançado'].map((d) {
                    final isSelected = difficulty == d;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(d),
                        labelStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? AppColors.onPrimaryFixed
                              : AppColors.onSurfaceVariant,
                        ),
                        selected: isSelected,
                        onSelected: (_) => setDialogState(() => difficulty = d),
                        backgroundColor: AppColors.surfaceContainer,
                        selectedColor: AppColors.primaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryContainer
                                : AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Descrição (opcional)',
                    labelStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                  style: const TextStyle(color: AppColors.primary),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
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
                        onPressed: () async {
                          final name = nameController.text.trim();
                          if (name.isNotEmpty) {
                            final updated = GymExercise(
                              id: exercise.id,
                              name: name,
                              muscleGroup: group,
                              type: type,
                              equipment: equipment,
                              difficulty: difficulty,
                              description: descriptionController.text.trim(),
                              isCustom: true,
                            );
                            await GymRepository().updateCustomExercise(updated);
                            if (context.mounted) {
                              Navigator.pop(context);
                              setState(() {});
                            }
                          }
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
        ),
      ),
    );
  }

  Future<void> _confirmAndDeleteExercise(GymExercise exercise) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Excluir Exercício',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Deseja excluir "${exercise.name}" permanentemente?',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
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

    if (confirmed == true && context.mounted) {
      await GymRepository().deleteCustomExercise(exercise.id);
      setState(() {});
    }
  }

  List<GymExercise> _getFilteredExercises() {
    final query = _searchController.text.toLowerCase().trim();
    List<GymExercise> list = GymRepository().getAllExercises();

    if (_selectedGroup != 'Todos') {
      list = list.where((e) => e.muscleGroup == _selectedGroup).toList();
    }

    if (_selectedType == 'Musculação') {
      list = list.where((e) => e.type == 'gym').toList();
    } else if (_selectedType == 'Calistenia') {
      list = list.where((e) => e.type == 'calisthenics').toList();
    }

    if (query.isNotEmpty) {
      list = list.where((e) => e.name.toLowerCase().contains(query)).toList();
    }

    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredExercises();

    final Map<String, List<GymExercise>> grouped = {};
    for (var ex in filtered) {
      grouped.putIfAbsent(ex.muscleGroup, () => []).add(ex);
    }

    return Column(
      children: [
        // Search bar and add button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: AppColors.primary),
                  decoration: InputDecoration(
                    hintText: 'Buscar exercício...',
                    hintStyle: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.onSurfaceVariant,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: AppColors.onSurfaceVariant,
                            ),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceContainer,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: _showAddExerciseDialog,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.add,
                    color: AppColors.onPrimaryFixed,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Exercise Type filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: Row(
            children: ['Todos', 'Musculação', 'Calistenia'].map((type) {
              final isSelected = _selectedType == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  showCheckmark: false,
                  label: Text(type),
                  labelStyle: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? AppColors.onPrimaryFixed
                        : AppColors.onSurfaceVariant,
                  ),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedType = type;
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
        ),

        // Muscle Group filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Row(
            children: _muscleGroups.map((group) {
              final isSelected = _selectedGroup == group;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  showCheckmark: false,
                  label: Text(group),
                  labelStyle: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? AppColors.onPrimaryFixed
                        : AppColors.onSurfaceVariant,
                  ),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedGroup = group;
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
        ),
        const SizedBox(height: 12),

        // Exercises list
        Expanded(
          child: filtered.isEmpty
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_off,
                      color: AppColors.outlineVariant,
                      size: 64,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Nenhum exercício encontrado',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Anybody',
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  itemCount: grouped.keys.length,
                  itemBuilder: (context, idx) {
                    final groupName = grouped.keys.elementAt(idx);
                    final groupExercises = grouped[groupName]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Text(
                                groupName.toUpperCase(),
                                style: const TextStyle(
                                  fontFamily: 'Anybody',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryContainer,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Divider(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.2,
                                  ),
                                  thickness: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...groupExercises.map((exercise) {
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: AppColors.surfaceContainer,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: AppColors.outlineVariant.withValues(
                                  alpha: 0.15,
                                ),
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              onTap: () async {
                                if (widget.selectMode) {
                                  Navigator.of(context).pop(exercise);
                                } else {
                                  final result = await showExerciseDetailSheet(
                                    context,
                                    exercise,
                                  );
                                  if (result == 'edit' && context.mounted) {
                                    _showEditExerciseDialog(exercise);
                                  } else if (result == 'delete' &&
                                      context.mounted) {
                                    await _confirmAndDeleteExercise(exercise);
                                  }
                                }
                              },
                              leading: ExerciseMedia(
                                exercise: exercise,
                                width: 72,
                                height: 58,
                                animate: false,
                                showBadge: false,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              title: Text(
                                exercise.name,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                exercise.type == 'calisthenics'
                                    ? 'Calistenia • ${exercise.equipment}'
                                    : 'Musculação • ${exercise.equipment}',
                                style: TextStyle(
                                  color: AppColors.onSurfaceVariant.withValues(
                                    alpha: 0.7,
                                  ),
                                  fontSize: 11,
                                ),
                              ),
                              trailing: widget.selectMode
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.info_outline,
                                            color: AppColors.primaryContainer,
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              showExerciseDetailSheet(
                                                context,
                                                exercise,
                                              ),
                                        ),
                                        const Icon(
                                          Icons.check_circle_outline,
                                          color: AppColors.outlineVariant,
                                          size: 20,
                                        ),
                                      ],
                                    )
                                  : const Icon(
                                      Icons.info_outline,
                                      color: AppColors.onSurfaceVariant,
                                      size: 20,
                                    ),
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}
