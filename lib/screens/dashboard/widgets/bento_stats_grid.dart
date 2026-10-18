import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/workout_repository.dart';
import '../../../repositories/goal_repository.dart';
import '../../../repositories/custom_plan_repository.dart';
import '../../../models/training_plan.dart';
import '../../corrida_ativa/corrida_ativa_screen.dart';
import '../../planos_de_treino/details/plan_detail_screen.dart';
import '../../planos_de_treino/details/data_5km.dart';
import '../../planos_de_treino/details/data_run_5km.dart';
import '../../planos_de_treino/details/data_bike.dart';
import '../../planos_de_treino/details/data_plank.dart';
import '../../planos_de_treino/details/data_jump_rope.dart';
import '../../planos_de_treino/details/data_push_up.dart';

class BentoStatsGrid extends StatelessWidget {
  const BentoStatsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 430;
        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: narrow ? 1 : 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: narrow ? 2.3 : 1.1,
          children: const [_MonthlyDistanceCard(), _NextRunCard()],
        );
      },
    );
  }
}

class _MonthlyDistanceCard extends StatelessWidget {
  const _MonthlyDistanceCard();

  double _calculateMonthlyMileage() {
    final now = DateTime.now();
    double monthlyMileage = 0.0;
    for (var w in WorkoutRepository().workouts) {
      if (w.date.year == now.year && w.date.month == now.month) {
        monthlyMileage += w.distance ?? 0.0;
      }
    }
    return monthlyMileage;
  }

  String _getMonthName(int month) {
    const months = [
      'JANEIRO',
      'FEVEREIRO',
      'MARÇO',
      'ABRIL',
      'MAIO',
      'JUNHO',
      'JULHO',
      'AGOSTO',
      'SETEMBRO',
      'OUTUBRO',
      'NOVEMBRO',
      'DEZEMBRO',
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthName = _getMonthName(now.month);
    final monthlyMileage = _calculateMonthlyMileage();

    // Monthly goal is weekly goal * 4
    final weeklyGoal = GoalRepository().weeklyGoalKm;
    final monthlyGoal = weeklyGoal > 0 ? weeklyGoal * 4 : 80.0;
    final progress = (monthlyMileage / monthlyGoal).clamp(0.0, 1.0);
    final progressPercent = (progress * 100).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TOTAL DE $monthName',
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${monthlyMileage.toStringAsFixed(1)} KM',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'JetBrains Mono',
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Meta: ${monthlyGoal.toStringAsFixed(0)} km',
                    style: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    '$progressPercent%',
                    style: const TextStyle(
                      color: AppColors.primaryContainer,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'JetBrains Mono',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.outlineVariant.withValues(
                    alpha: 0.2,
                  ),
                  color: AppColors.primaryContainer,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NextRunCard extends StatelessWidget {
  const _NextRunCard();

  Map<String, dynamic>? _findNextInPlan(TrainingPlan plan) {
    for (var weekIdx = 0; weekIdx < plan.weeks.length; weekIdx++) {
      final week = plan.weeks[weekIdx];
      for (
        var sessionIdx = 0;
        sessionIdx < week.workouts.length;
        sessionIdx++
      ) {
        final session = week.workouts[sessionIdx];
        final matchTitle = 'Semana ${week.weekNumber} - ${session.title}';
        final isCompleted = WorkoutRepository().isPlanSessionCompleted(
          planTitle: plan.title,
          title: matchTitle,
          modality: session.modality,
        );
        if (!isCompleted) {
          return {
            'title': session.title,
            'subtitle': '${plan.title} • S${week.weekNumber}',
            'session': session,
            'plan': plan,
            'weekIndex': weekIdx,
            'sessionIndex': sessionIdx,
          };
        }
      }
    }
    return null;
  }

  Map<String, dynamic> _findNextWorkout() {
    final allPlans = [
      plan5kmCorrida,
      plan5km,
      planBike,
      planBikeIntermediate,
      planBikeAdvanced,
      planPlankBeginner,
      planPlankIntermediate,
      planPlankAdvanced,
      planJumpRopeBeginner,
      planJumpRopeIntermediate,
      planJumpRopeAdvanced,
      planPushUpBeginner,
      planPushUpIntermediate,
      planPushUpAdvanced,
    ];

    final selectedTitle = GoalRepository().selectedPlanTitle;
    if (selectedTitle != null) {
      final selectedPlan = allPlans
          .where((p) => p.title == selectedTitle)
          .firstOrNull;
      if (selectedPlan != null) {
        final result = _findNextInPlan(selectedPlan);
        if (result != null) return result;
      }
    }

    TrainingPlan? activePlan;
    DateTime? lastCompletedDate;

    for (var plan in allPlans) {
      for (var week in plan.weeks) {
        for (var session in week.workouts) {
          final matchTitle = 'Semana ${week.weekNumber} - ${session.title}';
          final completedSession = WorkoutRepository()
              .findPlanSessionCompletion(
                planTitle: plan.title,
                title: matchTitle,
                modality: session.modality,
              );
          if (completedSession != null) {
            if (lastCompletedDate == null ||
                completedSession.date.isAfter(lastCompletedDate)) {
              lastCompletedDate = completedSession.date;
              activePlan = plan;
            }
          }
        }
      }
    }

    if (activePlan != null) {
      final result = _findNextInPlan(activePlan);
      if (result != null) return result;
    }

    final customWorkouts = CustomPlanRepository().customWorkouts;
    if (customWorkouts.isNotEmpty) {
      return {
        'title': customWorkouts.first.title,
        'subtitle': 'Treino Personalizado',
        'session': customWorkouts.first,
      };
    }

    final defaultSession = plan5kmCorrida.weeks.first.workouts.first;
    return {
      'title': defaultSession.title,
      'subtitle': '${plan5kmCorrida.title} • Semana 1',
      'session': defaultSession,
      'plan': plan5kmCorrida,
      'weekIndex': 0,
      'sessionIndex': 0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final nextWorkout = _findNextWorkout();
    final String title = nextWorkout['title'];
    final String subtitle = nextWorkout['subtitle'];
    final WorkoutSession session = nextWorkout['session'];
    final selectedTitle = GoalRepository().selectedPlanTitle;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          left: BorderSide(
            color: selectedTitle != null
                ? AppColors.primaryContainer
                : AppColors.primaryContainer.withValues(alpha: 0.5),
            width: selectedTitle != null ? 4 : 2,
          ),
        ),
      ),
      child: InkWell(
        onTap: () async {
          final TrainingPlan? plan = nextWorkout['plan'] as TrainingPlan?;
          if (plan != null) {
            final weekIdx = nextWorkout['weekIndex'] as int;
            final sessionIdx = nextWorkout['sessionIndex'] as int;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => PlanDetailScreen(
                  plan: plan,
                  initialWeekIndex: weekIdx,
                  initialSessionIndex: sessionIdx,
                ),
              ),
            );
          } else {
            final stretched = await CorridaAtivaScreen.showPreWorkoutDialog(
              context,
              title,
              session.intervals,
              session.modality,
            );
            if (stretched == null || !context.mounted) return;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => CorridaAtivaScreen(
                  intervals: stretched,
                  title: title,
                  modality: session.modality,
                  askStretching: false,
                ),
              ),
            );
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        selectedTitle != null ? 'PRÓXIMO DO PLANO' : 'SEGUINTE',
                        style: const TextStyle(
                          color: AppColors.primaryContainer,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (selectedTitle != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer.withValues(
                            alpha: 0.2,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'FOCO',
                          style: TextStyle(
                            color: AppColors.primaryContainer,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 10,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.play_arrow_rounded,
                  color: AppColors.primaryContainer,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
