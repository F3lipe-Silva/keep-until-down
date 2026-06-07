import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../repositories/workout_repository.dart';
import '../../repositories/goal_repository.dart';
import '../../repositories/profile_repository.dart';
import '../corrida_ativa/corrida_ativa_screen.dart';
import '../../models/workout_interval.dart';
import '../../models/activity_modality.dart';
import 'widgets/bento_stats_grid.dart';
import 'widgets/weekly_momentum_chart.dart';
import 'widgets/progression_map.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await ProfileRepository().load();
    await WorkoutRepository().loadWorkouts();
    await GoalRepository().loadGoal();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final workouts = WorkoutRepository().workouts;
    final totalDistance = workouts.fold(0.0, (sum, w) => sum + (w.distance ?? 0.0));
    final totalTime = workouts.fold(0, (sum, w) => sum + w.totalSeconds);
    
    // Convert seconds to H and M
    final hours = totalTime ~/ 3600;
    final minutes = (totalTime % 3600) ~/ 60;
    final timeString = hours > 0 ? '${hours}H ${minutes}M' : '${minutes}M';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.primaryContainer,
        backgroundColor: AppColors.surfaceContainer,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 60),
              _buildGreeting(context),
              const SizedBox(height: 24),
              _buildQuickAction(context),
              const SizedBox(height: 24),
              _buildWeeklyGoalCard(context),
              const SizedBox(height: 24),
              const BentoStatsGrid(),
              const SizedBox(height: 24),
              const WeeklyMomentumChart(),
              const SizedBox(height: 24),
              const ProgressionMap(),
              const SizedBox(height: 24),
              const Text('ESTATÍSTICAS GERAIS', style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const SizedBox(height: 16),
              _buildStatsRow(context, totalDistance, timeString),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  double _calculateWeeklyMileage() {
    final now = DateTime.now();
    // Start of the week (Monday)
    final startOfWeek = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    
    double weeklyMileage = 0.0;
    for (var w in WorkoutRepository().workouts) {
      if (w.date.isAfter(startOfWeek)) {
        weeklyMileage += w.distance ?? 0.0;
      }
    }
    return weeklyMileage;
  }

  void _showEditGoalDialog() {
    final controller = TextEditingController(text: GoalRepository().weeklyGoalKm.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text('Ajustar Meta Semanal', style: TextStyle(color: AppColors.primary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Defina sua meta de distância para esta semana (km):', style: TextStyle(color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: AppColors.primary, fontFamily: 'JetBrains Mono'),
              decoration: const InputDecoration(
                suffixText: 'km',
                suffixStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.outlineVariant)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primaryContainer)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () async {
              final newGoal = double.tryParse(controller.text);
              if (newGoal != null && newGoal > 0) {
                await GoalRepository().setWeeklyGoal(newGoal);
                if (context.mounted) {
                  Navigator.of(context).pop();
                  setState(() {});
                }
              }
            },
            child: const Text('SALVAR', style: TextStyle(color: AppColors.primaryContainer)),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyGoalCard(BuildContext context) {
    final weeklyGoal = GoalRepository().weeklyGoalKm;
    final weeklyMileage = _calculateWeeklyMileage();
    final progress = weeklyGoal > 0 ? (weeklyMileage / weeklyGoal).clamp(0.0, 1.0) : 0.0;
    final progressPercent = (progress * 100).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'META SEMANAL',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: AppColors.primaryContainer, size: 18),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: _showEditGoalDialog,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: weeklyMileage.toStringAsFixed(1),
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const TextSpan(
                      text: ' de ',
                      style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 14),
                    ),
                    TextSpan(
                      text: '${weeklyGoal.toStringAsFixed(0)} km',
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$progressPercent%',
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryContainer,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.outlineVariant.withValues(alpha: 0.3),
              color: AppColors.primaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreeting(BuildContext context) {
    final name = ProfileRepository().name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Olá, $name!',
          style: const TextStyle(color: AppColors.onSurface, fontSize: 32, fontWeight: FontWeight.bold, fontFamily: 'Anybody'),
        ),
        const SizedBox(height: 4),
        const Text('Pronto para superar seus limites hoje?', style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 16)),
      ],
    );
  }

  Widget _buildQuickAction(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text('INICIAR NOVA SESSÃO', style: TextStyle(color: AppColors.primaryContainer, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => CorridaAtivaScreen(
                        title: 'Corrida Livre',
                        modality: ActivityModality.run,
                        intervals: [
                          WorkoutInterval(type: ActivityType.run, durationSeconds: 1800),
                        ],
                      ),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryContainer, foregroundColor: AppColors.onPrimaryFixed, padding: const EdgeInsets.symmetric(vertical: 20)),
                  child: const Text('CORRIDA LIVRE', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, double totalDistance, String timeString) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildStatCard(context, 'DISTÂNCIA TOTAL', '${totalDistance.toStringAsFixed(1)} KM')),
            const SizedBox(width: 16),
            Expanded(child: _buildStatCard(context, 'TREINOS', '${WorkoutRepository().workouts.length}')),
          ],
        ),
        const SizedBox(height: 16),
        _buildStatCard(context, 'TEMPO TOTAL', timeString, fullWidth: true),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value, {bool fullWidth = false}) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: AppColors.primary, fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'JetBrains Mono')),
        ],
      ),
    );
  }
}
