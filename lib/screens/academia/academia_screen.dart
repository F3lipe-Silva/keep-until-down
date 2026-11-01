import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../repositories/gym_repository.dart';
import '../../models/gym_workout.dart';
import 'create_ficha_screen.dart';
import 'active_gym_screen.dart';
import 'widgets/exercise_library_view.dart';
import 'widgets/exercise_media.dart';
import '../../widgets/profile_avatar_button.dart';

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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var currentSheet = sheet;
        return StatefulBuilder(
          builder: (ctx, setPreviewState) {
            final media = MediaQuery.of(ctx);
            final totalSets = currentSheet.exercises.fold(
              0,
              (sum, e) => sum + e.sets.length,
            );
            final groups = currentSheet.exercises
                .map((e) => e.exercise.muscleGroup)
                .toSet();

            return SizedBox(
              height: media.size.height * 0.9,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 2),
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.4,
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  currentSheet.name.toUpperCase(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Anybody',
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.history_rounded,
                                      size: 14,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        _formatLastCompleted(
                                          currentSheet.lastCompleted,
                                        ),
                                        style: TextStyle(
                                          color: AppColors.onSurfaceVariant
                                              .withValues(alpha: 0.8),
                                          fontSize: 12,
                                          fontFamily: 'JetBrains Mono',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.onSurfaceVariant,
                            ),
                            tooltip: 'Fechar',
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildPreviewStat(
                                  label: 'EXERCÍCIOS',
                                  value: '${currentSheet.exercises.length}',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildPreviewStat(
                                  label: 'SÉRIES',
                                  value: '$totalSets',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildPreviewStat(
                                  label: 'GRUPOS',
                                  value: '${groups.length}',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.only(
                              left: 14,
                              right: 8,
                              top: 10,
                              bottom: 10,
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
                              children: [
                                const Icon(
                                  Icons.timer_outlined,
                                  color: AppColors.primaryContainer,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'DESCANSO',
                                        style: TextStyle(
                                          color: AppColors.onSurfaceVariant,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${currentSheet.restBetweenSets}s entre séries • '
                                        '${currentSheet.restBetweenExercises}s entre exercícios',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    final updated =
                                        await _showRestSettingsDialog(
                                          ctx,
                                          currentSheet,
                                          isPreset: isPreset,
                                        );
                                    if (updated != null && ctx.mounted) {
                                      setPreviewState(() {
                                        currentSheet = updated;
                                      });
                                    }
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.primaryContainer,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'EDITAR',
                                    style: TextStyle(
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
                              const Text(
                                'EXERCÍCIOS',
                                style: TextStyle(
                                  fontFamily: 'Anybody',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryContainer,
                                  letterSpacing: 1,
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
                              const SizedBox(width: 8),
                              Text(
                                '${currentSheet.exercises.length}',
                                style: const TextStyle(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (currentSheet.exercises.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 28,
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Column(
                                children: [
                                  Icon(
                                    Icons.fitness_center_outlined,
                                    color: AppColors.outlineVariant,
                                    size: 40,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Nenhum exercício nesta ficha',
                                    style: TextStyle(
                                      color: AppColors.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            for (
                              var i = 0;
                              i < currentSheet.exercises.length;
                              i++
                            )
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _buildPreviewExerciseCard(
                                  currentSheet.exercises[i],
                                  i,
                                ),
                              ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        border: Border(
                          top: BorderSide(
                            color: AppColors.outlineVariant.withValues(
                              alpha: 0.2,
                            ),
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
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.onSurfaceVariant,
                                side: BorderSide(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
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
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _startWorkout(
                                  context,
                                  currentSheet,
                                  isPreset: isPreset,
                                );
                              },
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 20,
                              ),
                              label: const Text(
                                'INICIAR TREINO',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryContainer,
                                foregroundColor: AppColors.onPrimaryFixed,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildPreviewStat({required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Anybody',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryContainer,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewExerciseCard(GymWorkoutExercise exercise, int index) {
    final sets = exercise.sets;
    final totalReps = sets.fold(0, (sum, s) => sum + s.reps);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            margin: const EdgeInsets.only(top: 2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                color: AppColors.primaryContainer,
                fontWeight: FontWeight.bold,
                fontSize: 11,
                fontFamily: 'Anybody',
              ),
            ),
          ),
          const SizedBox(width: 8),
          ExerciseMedia(
            exercise: exercise.exercise,
            width: 52,
            height: 48,
            animate: false,
            showBadge: false,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.exercise.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${exercise.exercise.muscleGroup} • '
                  '${exercise.exercise.equipment} • '
                  '${sets.length} séries • $totalReps reps',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                    fontSize: 10,
                  ),
                ),
                if (sets.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: sets.asMap().entries.map((entry) {
                      final set = entry.value;
                      final weight = set.weight;
                      final weightLabel = weight % 1 == 0
                          ? weight.toStringAsFixed(0)
                          : weight.toStringAsFixed(1);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.outlineVariant.withValues(
                              alpha: 0.2,
                            ),
                          ),
                        ),
                        child: Text(
                          '${set.reps} reps'
                          '${weight > 0 ? ' • $weightLabel kg' : ''}',
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant.withValues(
                              alpha: 0.8,
                            ),
                            fontSize: 9,
                            fontFamily: 'JetBrains Mono',
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<GymWorkoutSheet?> _showRestSettingsDialog(
    BuildContext context,
    GymWorkoutSheet sheet, {
    required bool isPreset,
  }) {
    int tempSets = sheet.restBetweenSets;
    int tempExercises = sheet.restBetweenExercises;
    return showDialog<GymWorkoutSheet>(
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
                if (ctx.mounted) Navigator.pop(ctx, updatedSheet);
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

  void _showEditRestNumberDialog({
    required String title,
    required int currentValue,
    required ValueChanged<int> onSave,
  }) {
    final controller = TextEditingController(text: '$currentValue');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Descanso: $title',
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
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
          decoration: InputDecoration(
            hintText: '0',
            suffixText: 's',
            suffixStyle: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 16,
              color: AppColors.onSurfaceVariant,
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
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 5 && parsed <= 600) {
                onSave(parsed);
              }
              Navigator.pop(context);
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
        InkWell(
          onTap: () => _showEditRestNumberDialog(
            title: label,
            currentValue: value,
            onSave: onChanged,
          ),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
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
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(
            Icons.add_circle,
            color: AppColors.primaryContainer,
            size: 24,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: value < 600 ? () => onChanged(value + 15) : null,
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
        actions: const [ProfileAvatarButton()],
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
          SizedBox(
            width: double.infinity,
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
