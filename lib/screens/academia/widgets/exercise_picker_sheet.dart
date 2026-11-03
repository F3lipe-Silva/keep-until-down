import 'package:flutter/material.dart';

import '../../../models/gym_workout.dart';
import '../../../theme/app_theme.dart';
import 'exercise_detail_dialog.dart';
import 'exercise_media.dart';

/// Abre o seletor de exercícios em formato de bottom sheet.
///
/// Retorna a lista de exercícios escolhidos (na ordem de seleção) ou `null`
/// quando o usuário fecha sem confirmar.
Future<List<GymExercise>?> showExercisePickerSheet({
  required BuildContext context,
  required String title,
  required List<GymExercise> exercises,
  bool multiSelect = false,
  String? subtitle,
  String? initialGroup,
}) {
  return showModalBottomSheet<List<GymExercise>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final media = MediaQuery.of(ctx);
      final keyboard = media.viewInsets.bottom;
      // Com o teclado aberto o sheet aproveita quase toda a área livre.
      final available = media.size.height - keyboard;
      final height = available * (keyboard > 0 ? 0.99 : 0.92);
      return Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: SizedBox(
          height: height,
          child: ExercisePickerSheet(
            title: title,
            subtitle: subtitle,
            exercises: exercises,
            multiSelect: multiSelect,
            initialGroup: initialGroup,
          ),
        ),
      );
    },
  );
}

class ExercisePickerSheet extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<GymExercise> exercises;
  final bool multiSelect;
  final String? initialGroup;

  const ExercisePickerSheet({
    super.key,
    required this.title,
    required this.exercises,
    this.subtitle,
    this.multiSelect = false,
    this.initialGroup,
  });

  @override
  State<ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<ExercisePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final List<GymExercise> _selected = [];

  late List<String> _groups;
  String _selectedGroup = 'Todos';

  /// Com o teclado aberto os filtros ficam recolhidos por padrão para sobrar
  /// espaço para a lista de exercícios.
  bool _filtersExpanded = false;

  @override
  void initState() {
    super.initState();
    const preferredOrder = [
      'Peito',
      'Costas',
      'Pernas',
      'Ombros',
      'Bíceps',
      'Tríceps',
      'Abdômen',
    ];
    final found = widget.exercises.map((e) => e.muscleGroup).toSet().toList();
    found.sort((a, b) {
      final ai = preferredOrder.indexOf(a);
      final bi = preferredOrder.indexOf(b);
      if (ai != -1 && bi != -1) return ai.compareTo(bi);
      if (ai != -1) return -1;
      if (bi != -1) return 1;
      return a.compareTo(b);
    });
    _groups = ['Todos', ...found];

    final initial = widget.initialGroup;
    if (initial != null && found.contains(initial)) {
      _selectedGroup = initial;
    }

    _searchController.addListener(() => setState(() {}));
    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _toggleSelection(GymExercise exercise) {
    final index = _selected.indexWhere((e) => e.id == exercise.id);
    setState(() {
      if (index >= 0) {
        _selected.removeAt(index);
      } else {
        if (!widget.multiSelect) {
          _selected
            ..clear()
            ..add(exercise);
        } else {
          _selected.add(exercise);
        }
      }
    });
  }

  List<GymExercise> _filteredExercises() {
    final query = _searchController.text.toLowerCase().trim();
    List<GymExercise> list = widget.exercises;

    if (_selectedGroup != 'Todos') {
      list = list.where((e) => e.muscleGroup == _selectedGroup).toList();
    }

    if (query.isNotEmpty) {
      list = list
          .where(
            (e) =>
                e.name.toLowerCase().contains(query) ||
                e.muscleGroup.toLowerCase().contains(query) ||
                e.equipment.toLowerCase().contains(query),
          )
          .toList();
    }

    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Widget _buildChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        showCheckmark: false,
        label: Text(label),
        labelStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isSelected
              ? AppColors.onPrimaryFixed
              : AppColors.onSurfaceVariant,
        ),
        selected: isSelected,
        onSelected: (_) => onTap(),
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
  }

  Widget _buildCompactToggleChip({required bool expanded}) {
    final hasFilter = _selectedGroup != 'Todos';
    final highlighted = hasFilter || expanded;

    return InkWell(
      onTap: () => setState(() => _filtersExpanded = !expanded),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: highlighted
              ? AppColors.primaryContainer.withValues(alpha: 0.15)
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlighted
                ? AppColors.primaryContainer
                : AppColors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.tune,
              size: 15,
              color: highlighted
                  ? AppColors.primaryContainer
                  : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              expanded ? 'OCULTAR' : 'FILTROS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.6,
                fontFamily: 'Anybody',
                color: highlighted
                    ? AppColors.primary
                    : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Versão de uma linha dos filtros, usada enquanto o teclado está aberto.
  Widget _buildCompactFilterBar() {
    if (!_filtersExpanded) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
        child: Row(
          children: [
            _buildCompactToggleChip(expanded: false),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _selectedGroup == 'Todos'
                    ? 'Nenhum filtro aplicado'
                    : _selectedGroup,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _selectedGroup == 'Todos'
                      ? AppColors.onSurfaceVariant.withValues(alpha: 0.6)
                      : AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
      child: Row(
        children: [
          _buildCompactToggleChip(expanded: true),
          const SizedBox(width: 10),
          for (final group in _groups)
            _buildChip(
              label: group,
              isSelected: _selectedGroup == group,
              onTap: () => setState(() => _selectedGroup = group),
            ),
        ],
      ),
    );
  }

  Widget _buildExerciseCard(GymExercise exercise) {
    final selectIndex = _selected.indexWhere((e) => e.id == exercise.id);
    final isSelected = selectIndex >= 0;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: isSelected
          ? AppColors.primaryContainer.withValues(alpha: 0.12)
          : AppColors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? AppColors.primaryContainer
              : AppColors.outlineVariant.withValues(alpha: 0.15),
          width: isSelected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => _toggleSelection(exercise),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              ExerciseMedia(
                exercise: exercise,
                width: 64,
                height: 52,
                animate: false,
                showBadge: false,
                borderRadius: BorderRadius.circular(10),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${exercise.muscleGroup} • ${exercise.equipment}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.info_outline,
                  color: AppColors.onSurfaceVariant,
                  size: 20,
                ),
                tooltip: 'Detalhes do exercício',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => showExerciseDetailSheet(context, exercise),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryContainer
                      : AppColors.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryContainer
                        : AppColors.outlineVariant.withValues(alpha: 0.6),
                    width: isSelected ? 2 : 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppColors.primaryContainer.withValues(
                              alpha: 0.4,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: isSelected
                    ? (widget.multiSelect
                          ? Text(
                              '${selectIndex + 1}',
                              style: const TextStyle(
                                color: AppColors.onPrimaryFixed,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                fontFamily: 'Anybody',
                              ),
                            )
                          : const Icon(
                              Icons.check,
                              color: AppColors.onPrimaryFixed,
                              size: 18,
                            ))
                    : const Icon(
                        Icons.add,
                        color: AppColors.onSurfaceVariant,
                        size: 18,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedPreview() {
    if (!widget.multiSelect || _selected.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_selected.length}',
                style: const TextStyle(
                  color: AppColors.onPrimaryFixed,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  fontFamily: 'Anybody',
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'ORDEM DE SELEÇÃO',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                fontFamily: 'Anybody',
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => setState(_selected.clear),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  'Limpar',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _selected.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final ex = _selected[index];
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.primaryContainer.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: AppColors.onPrimaryFixed,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Anybody',
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 150),
                      child: Text(
                        ex.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => _toggleSelection(ex),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildFooter() {
    final hasSelection = _selected.isNotEmpty;
    final keyboardOpen =
        _searchFocus.hasFocus || MediaQuery.viewInsetsOf(context).bottom > 0;
    final label = widget.multiSelect
        ? (hasSelection
              ? 'ADICIONAR (${_selected.length}) EXERCÍCIO${_selected.length > 1 ? 'S' : ''}'
              : 'TOQUE NOS EXERCÍCIOS PARA SELECIONAR')
        : (hasSelection ? 'SUBSTITUIR EXERCÍCIO' : 'SELECIONE UM EXERCÍCIO');

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        keyboardOpen ? 8 : 12,
        16,
        keyboardOpen ? 8 : 14,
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!keyboardOpen) _buildSelectedPreview(),
          ElevatedButton(
            onPressed: hasSelection
                ? () =>
                      Navigator.of(context).pop(List<GymExercise>.of(_selected))
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
              disabledBackgroundColor: AppColors.surfaceContainer,
              disabledForegroundColor: AppColors.onSurfaceVariant.withValues(
                alpha: 0.4,
              ),
              minimumSize: Size(double.infinity, keyboardOpen ? 46 : 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  hasSelection
                      ? Icons.check_circle_rounded
                      : Icons.touch_app_outlined,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      letterSpacing: 0.5,
                      fontFamily: 'Anybody',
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

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredExercises();

    final Map<String, List<GymExercise>> grouped = {};
    for (final exercise in filtered) {
      grouped.putIfAbsent(exercise.muscleGroup, () => []).add(exercise);
    }

    // Com o teclado aberto o cabeçalho fica mais baixo e os filtros são
    // recolhidos, garantindo área útil para a lista.
    final keyboardOpen =
        _searchFocus.hasFocus || MediaQuery.viewInsetsOf(context).bottom > 0;
    final compactFilters = keyboardOpen && !_filtersExpanded;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Com o teclado aberto, alça e título são ocultados; o fechar vai
          // para o lado da busca e sobra mais espaço para a lista.
          if (!keyboardOpen) ...[
            // Alça de arraste
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 2),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Cabeçalho
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontFamily: 'Anybody',
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Substituindo "${widget.subtitle}"',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.onSurfaceVariant.withValues(
                                alpha: 0.8,
                              ),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: AppColors.onSurfaceVariant,
                      size: 20,
                    ),
                    tooltip: 'Fechar',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ],

          // Busca
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              keyboardOpen ? 6 : 16,
              keyboardOpen ? 4 : 8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocus,
                    style: const TextStyle(color: AppColors.primary),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Buscar exercício...',
                      hintStyle: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                      ),
                      isDense: keyboardOpen,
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
                              onPressed: _searchController.clear,
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.surfaceContainer,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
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
                  ),
                ),
                if (keyboardOpen) ...[
                  const SizedBox(width: 2),
                  IconButton(
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      color: AppColors.onSurfaceVariant,
                      size: 26,
                    ),
                    tooltip: 'Fechar',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 40,
                      minHeight: 40,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ],
            ),
          ),

          // Filtros
          if (compactFilters)
            _buildCompactFilterBar()
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Row(
                children: [
                  for (final group in _groups)
                    _buildChip(
                      label: group,
                      isSelected: _selectedGroup == group,
                      onTap: () => setState(() => _selectedGroup = group),
                    ),
                ],
              ),
            ),
          SizedBox(height: keyboardOpen ? 4 : 8),

          // Lista
          Expanded(
            child: filtered.isEmpty
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        color: AppColors.outlineVariant.withValues(alpha: 0.8),
                        size: keyboardOpen ? 36 : 56,
                      ),
                      SizedBox(height: keyboardOpen ? 6 : 12),
                      const Text(
                        'Nenhum exercício encontrado',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Anybody',
                        ),
                      ),
                      if (!keyboardOpen) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Tente outro termo ou filtro.',
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant.withValues(
                              alpha: 0.7,
                            ),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  )
                : ListView.builder(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      keyboardOpen ? 4 : 12,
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
                          ...groupExercises.map(_buildExerciseCard),
                        ],
                      );
                    },
                  ),
          ),

          if (_selected.isNotEmpty || !widget.multiSelect) _buildFooter(),
        ],
      ),
    );
  }
}
