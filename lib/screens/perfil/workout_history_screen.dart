import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../repositories/workout_repository.dart';
import '../../models/workout.dart';
import '../../models/activity_modality.dart';
import '../planos_de_treino/details/workout_detail_screen.dart';

enum SortOrder { newest, longest, fastest }

class WorkoutHistoryScreen extends StatefulWidget {
  const WorkoutHistoryScreen({super.key});

  @override
  State<WorkoutHistoryScreen> createState() => _WorkoutHistoryScreenState();
}

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  SortOrder _sortOrder = SortOrder.newest;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {});
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    return '$day/$month/$year';
  }

  String _calculateAveragePace(double? distanceKm, int totalSeconds) {
    if (distanceKm == null || distanceKm < 0.05) return '--:--';
    final paceDecimal = (totalSeconds / 60.0) / distanceKm;
    final minutes = paceDecimal.floor();
    final seconds = ((paceDecimal - minutes) * 60).round();
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  List<Workout> _getFilteredWorkouts() {
    final query = _searchController.text.toLowerCase().trim();
    List<Workout> list = List.from(WorkoutRepository().workouts);

    if (query.isNotEmpty) {
      list = list.where((w) => w.title.toLowerCase().contains(query)).toList();
    }

    switch (_sortOrder) {
      case SortOrder.newest:
        list.sort((a, b) => b.date.compareTo(a.date));
        break;
      case SortOrder.longest:
        list.sort((a, b) => (b.distance ?? 0.0).compareTo(a.distance ?? 0.0));
        break;
      case SortOrder.fastest:
        list.sort((a, b) {
          final double paceA = (a.distance != null && a.distance! > 0.01)
              ? a.totalSeconds / a.distance!
              : double.infinity;
          final double paceB = (b.distance != null && b.distance! > 0.01)
              ? b.totalSeconds / b.distance!
              : double.infinity;
          return paceA.compareTo(paceB);
        });
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final filteredWorkouts = _getFilteredWorkouts();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: const Text(
          'HISTÓRICO DE ATIVIDADES',
          style: TextStyle(
            fontFamily: 'Anybody',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: AppColors.primary),
              decoration: InputDecoration(
                hintText: 'Buscar por título do treino...',
                hintStyle: const TextStyle(color: AppColors.onSurfaceVariant),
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

          // Sorting Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                _buildSortChip(SortOrder.newest, 'Mais Recentes'),
                const SizedBox(width: 8),
                _buildSortChip(SortOrder.longest, 'Mais Longas'),
                const SizedBox(width: 8),
                _buildSortChip(SortOrder.fastest, 'Mais Rápidas'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Workouts List
          Expanded(
            child: filteredWorkouts.isEmpty
                ? const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.fitness_center,
                        color: AppColors.outlineVariant,
                        size: 64,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Nenhuma atividade encontrada',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Anybody',
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    itemCount: filteredWorkouts.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final workout = filteredWorkouts[index];
                      return _buildWorkoutItem(workout);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortChip(SortOrder order, String label) {
    final isSelected = _sortOrder == order;
    return GestureDetector(
      onTap: () => setState(() => _sortOrder = order),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryContainer
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryContainer
                : AppColors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? AppColors.onPrimaryFixed
                : AppColors.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildWorkoutItem(Workout workout) {
    final dateStr = _formatDate(workout.date);
    final distanceStr = workout.distance != null
        ? '${workout.distance!.toStringAsFixed(2)} km'
        : '--';
    final paceStr = _calculateAveragePace(
      workout.distance,
      workout.totalSeconds,
    );

    final int hours = workout.totalSeconds ~/ 3600;
    final int minutes = (workout.totalSeconds % 3600) ~/ 60;
    final int seconds = workout.totalSeconds % 60;
    final durationStr = workout.completedManually
        ? '--'
        : hours > 0
        ? '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}'
        : '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    final bool hasDistance = workout.distance != null && workout.distance! > 0;

    final String exerciseName = workout.modality == ActivityModality.treadmill
        ? 'Esteira'
        : workout.modality == ActivityModality.stationaryBike
        ? 'Bicicleta'
        : workout.modality == ActivityModality.run
        ? 'Corrida'
        : workout.modality == ActivityModality.walk
        ? 'Caminhada'
        : workout.modality == ActivityModality.plank
        ? 'Prancha'
        : workout.modality == ActivityModality.pushUp
        ? 'Flexão'
        : workout.modality == ActivityModality.jumpRope
        ? 'Pular Corda'
        : workout.modality == ActivityModality.gym
        ? 'Academia'
        : 'Cardio';

    final String intervalsStr = workout.completedManually
        ? '--'
        : workout.totalIntervals != null
        ? '${workout.intervalsCompleted}/${workout.totalIntervals}'
        : '1/1';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => WorkoutDetailScreen(workout: workout),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (workout.completedManually) ...[
                  const Text(
                    'CONCLUÍDO MANUALMENTE',
                    style: TextStyle(
                      color: AppColors.primaryContainer,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        workout.title.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Anybody',
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      dateStr,
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (hasDistance) ...[
                      _buildStatCol('DISTÂNCIA', distanceStr),
                      _buildStatCol('TEMPO', durationStr),
                      _buildStatCol('PACE RITMO', '$paceStr /km'),
                    ] else ...[
                      _buildStatCol('EXERCÍCIO', exerciseName.toUpperCase()),
                      _buildStatCol('TEMPO', durationStr),
                      _buildStatCol(
                        workout.completedManually
                            ? 'DADOS MEDIDOS'
                            : 'INTERVALOS',
                        workout.completedManually
                            ? 'Indisponíveis'
                            : intervalsStr,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCol(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 9,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.primary,
            fontFamily: 'JetBrains Mono',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
