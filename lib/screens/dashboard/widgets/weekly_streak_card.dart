import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../models/workout.dart';
import '../../../theme/app_theme.dart';

/// Sequência semanal "tudo ou nada".
///
/// O usuário define quantos dias pretende treinar na semana (ex.: 4). Isso
/// libera `7 - meta` dias de descanso. Se os descansos passarem desse limite,
/// a semana inteira zera — mesmo que o usuário tenha treinado em alguns dias.
class WeeklyStreak {
  /// Valor exibido no card: dias treinados, ou 0 se a semana foi perdida.
  final int current;

  /// Dias treinados de fato nesta semana.
  final int trainedCount;

  /// Meta de treinos por semana (Configurações).
  final int weeklyTarget;

  /// Descansos permitidos na semana (7 - meta).
  final int allowedRest;

  /// Descansos já usados (dias passados sem treino + hoje, se for descanso).
  final int restDaysUsed;

  /// Descansos que ainda podem ser usados.
  final int remainingRest;

  /// A semana passou do limite de descanso e foi zerada.
  final bool weekLost;

  /// A meta de treinos da semana foi atingida.
  final bool targetMet;

  final bool trainedToday;

  /// Dias com pelo menos um treino (1 = segunda ... 7 = domingo).
  final Set<int> trainedWeekdays;

  /// Dias de descanso planejados na rotina.
  final Set<int> restWeekdays;

  /// Dias passados sem treino que não estavam planejados como descanso.
  final Set<int> missedWeekdays;

  /// Descansos que ultrapassaram o limite permitido.
  final Set<int> overBudgetWeekdays;

  final bool plannedRestToday;

  /// Próximo dia planejado como treino depois de hoje, se existir.
  final int? nextTrainingWeekday;

  const WeeklyStreak({
    required this.current,
    required this.trainedCount,
    required this.weeklyTarget,
    required this.allowedRest,
    required this.restDaysUsed,
    required this.remainingRest,
    required this.weekLost,
    required this.targetMet,
    required this.trainedToday,
    required this.trainedWeekdays,
    required this.restWeekdays,
    required this.missedWeekdays,
    required this.overBudgetWeekdays,
    required this.plannedRestToday,
    required this.nextTrainingWeekday,
  });

  factory WeeklyStreak.fromWorkouts(
    Iterable<Workout> workouts, {
    DateTime? now,
    Set<int> restWeekdays = const <int>{},
    int weeklyTarget = 4,
  }) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final monday = DateTime(
      today.year,
      today.month,
      today.day - (today.weekday - DateTime.monday),
    );

    final target = math.min(7, math.max(1, weeklyTarget));
    final allowedRest = 7 - target;

    final rest = restWeekdays
        .where(
          (weekday) => weekday >= DateTime.monday && weekday <= DateTime.sunday,
        )
        .toSet();

    final trained = <int>{};
    for (final workout in workouts) {
      final date = DateTime(
        workout.date.year,
        workout.date.month,
        workout.date.day,
      );
      if (date.isBefore(monday) || date.isAfter(today)) continue;
      trained.add(date.weekday);
    }

    // Conta os descansos já usados. Hoje só conta se estiver planejado como
    // descanso — assim o usuário não perde a semana antes de treinar no dia.
    final restUsed = <int>{};
    for (var weekday = DateTime.monday; weekday <= today.weekday; weekday++) {
      if (trained.contains(weekday)) continue;
      final isToday = weekday == today.weekday;
      final isPlannedRest = rest.contains(weekday);
      if (isToday && !isPlannedRest) continue;
      restUsed.add(weekday);
    }

    final missed = restUsed.where((weekday) => !rest.contains(weekday)).toSet();

    final overBudget = <int>{};
    var restCount = 0;
    for (var weekday = DateTime.monday; weekday <= today.weekday; weekday++) {
      if (!restUsed.contains(weekday)) continue;
      restCount++;
      if (restCount > allowedRest) overBudget.add(weekday);
    }

    final restDaysUsed = restUsed.length;
    final weekLost = restDaysUsed > allowedRest;
    final trainedCount = trained.length;
    final targetMet = trainedCount >= target;

    int? nextTraining;
    for (
      var weekday = today.weekday + 1;
      weekday <= DateTime.sunday;
      weekday++
    ) {
      if (!rest.contains(weekday)) {
        nextTraining = weekday;
        break;
      }
    }

    return WeeklyStreak(
      current: weekLost ? 0 : trainedCount,
      trainedCount: trainedCount,
      weeklyTarget: target,
      allowedRest: allowedRest,
      restDaysUsed: restDaysUsed,
      remainingRest: weekLost ? 0 : math.max(0, allowedRest - restDaysUsed),
      weekLost: weekLost,
      targetMet: targetMet,
      trainedToday: trained.contains(today.weekday),
      trainedWeekdays: trained,
      restWeekdays: rest,
      missedWeekdays: missed,
      overBudgetWeekdays: overBudget,
      plannedRestToday: rest.contains(today.weekday),
      nextTrainingWeekday: nextTraining,
    );
  }
}

/// Card da sequência semanal no estilo do app.
class WeeklyStreakCard extends StatelessWidget {
  final List<Workout> workouts;
  final DateTime? today;

  /// Dias de descanso da rotina semanal (1 = segunda ... 7 = domingo).
  final Set<int> restWeekdays;

  /// Meta de dias treinados por semana.
  final int weeklyTarget;

  const WeeklyStreakCard({
    super.key,
    required this.workouts,
    this.today,
    this.restWeekdays = const <int>{},
    this.weeklyTarget = 4,
  });

  static const _dayLabels = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
  static const _weekdayNames = [
    'segunda',
    'terça',
    'quarta',
    'quinta',
    'sexta',
    'sábado',
    'domingo',
  ];

  @override
  Widget build(BuildContext context) {
    final streak = WeeklyStreak.fromWorkouts(
      workouts,
      now: today,
      restWeekdays: restWeekdays,
      weeklyTarget: weeklyTarget,
    );
    final todayWeekday = (today ?? DateTime.now()).weekday;
    final hasMissed = streak.missedWeekdays.isNotEmpty;
    final hasOverBudget = streak.overBudgetWeekdays.isNotEmpty;
    final planOverBudget =
        !streak.weekLost && streak.restWeekdays.length > streak.allowedRest;

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: _semanticsLabel(streak),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                (streak.weekLost
                        ? Colors.redAccent
                        : AppColors.primaryContainer)
                    .withValues(alpha: 0.18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildFlame(!streak.weekLost && streak.trainedCount > 0),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${streak.current}',
                            style: TextStyle(
                              color: streak.weekLost
                                  ? AppColors.onSurfaceVariant
                                  : AppColors.primary,
                              fontFamily: 'Anybody',
                              fontSize: 30,
                              height: 1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                streak.current == 1
                                    ? 'DIA TREINADO'
                                    : 'DIAS TREINADOS',
                                maxLines: 1,
                                style: TextStyle(
                                  color: streak.weekLost
                                      ? AppColors.onSurfaceVariant
                                      : AppColors.primaryContainer,
                                  fontFamily: 'Anybody',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _caption(streak),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: streak.weekLost
                              ? Colors.redAccent.withValues(alpha: 0.9)
                              : AppColors.onSurfaceVariant,
                          fontSize: 12,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                _TargetBadge(target: streak.weeklyTarget),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (
                  var weekday = DateTime.monday;
                  weekday <= DateTime.sunday;
                  weekday++
                )
                  Expanded(
                    child: _DayCell(
                      label: _dayLabels[weekday - 1],
                      trained: streak.trainedWeekdays.contains(weekday),
                      isRest: streak.restWeekdays.contains(weekday),
                      isMissed: streak.missedWeekdays.contains(weekday),
                      isOverBudget: streak.overBudgetWeekdays.contains(weekday),
                      isToday: weekday == todayWeekday,
                      isFuture: weekday > todayWeekday,
                      margin: weekday == DateTime.monday
                          ? const EdgeInsets.only(right: 3)
                          : weekday == DateTime.sunday
                          ? const EdgeInsets.only(left: 3)
                          : const EdgeInsets.symmetric(horizontal: 3),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const _LegendItem(
                  color: AppColors.primaryContainer,
                  label: 'TREINO',
                ),
                _LegendItem(
                  icon: Icons.bedtime_rounded,
                  color: AppColors.primaryContainer.withValues(alpha: 0.7),
                  label: 'DESCANSO',
                ),
                if (hasMissed)
                  const _LegendItem(color: Colors.redAccent, label: 'FALTOU'),
                if (hasOverBudget)
                  const _LegendItem(
                    color: Colors.orangeAccent,
                    label: 'LIMITE',
                  ),
                if (streak.plannedRestToday &&
                    streak.nextTrainingWeekday != null)
                  _LegendItem(
                    icon: Icons.arrow_forward_rounded,
                    color: AppColors.primaryContainer,
                    label:
                        'PRÓXIMO: '
                        '${_weekdayNames[streak.nextTrainingWeekday! - 1].toUpperCase()}',
                  ),
              ],
            ),
            if (planOverBudget) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 12,
                    color: Colors.orangeAccent,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'ROTINA COM ${streak.restWeekdays.length} DESCANSOS · '
                      'LIMITE ${streak.allowedRest}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.orangeAccent,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _semanticsLabel(WeeklyStreak streak) {
    if (streak.weekLost) {
      return 'Semana zerada. ${streak.restDaysUsed} dias de descanso, '
          'limite ${streak.allowedRest}.';
    }
    return '${streak.trainedCount} dias treinados nesta semana. '
        'Meta: ${streak.weeklyTarget}. '
        'Restam ${streak.remainingRest} descansos.';
  }

  String _caption(WeeklyStreak streak) {
    if (streak.weekLost) {
      return 'Semana zerada: ${streak.restDaysUsed} descansos, '
          'limite ${streak.allowedRest}. A sequência voltou a zero.';
    }
    if (streak.targetMet) {
      return 'Meta batida! ${streak.trainedCount} dias treinados nesta semana.';
    }
    if (streak.remainingRest == 0) {
      return 'Limite de descanso atingido. Treine para não zerar a semana.';
    }
    if (streak.plannedRestToday) {
      return 'Hoje é descanso. Restam '
          '${_plural(streak.remainingRest, 'descanso', 'descansos')}.';
    }
    if (streak.trainedToday) {
      return 'Bom treino! ${streak.trainedCount} '
          '${streak.trainedCount == 1 ? 'dia' : 'dias'} nesta semana.';
    }
    final missing = streak.weeklyTarget - streak.trainedCount;
    return 'Faltam ${_plural(missing, 'treino', 'treinos')} para a meta. '
        'Restam ${_plural(streak.remainingRest, 'descanso', 'descansos')}.';
  }

  String _plural(int value, String singular, String plural) =>
      '$value ${value == 1 ? singular : plural}';

  Widget _buildFlame(bool active) {
    final color = active
        ? AppColors.primaryContainer
        : AppColors.onSurfaceVariant.withValues(alpha: 0.45);
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active
            ? AppColors.primaryContainer.withValues(alpha: 0.12)
            : AppColors.surfaceContainerHigh,
        border: Border.all(
          color: active
              ? AppColors.primaryContainer.withValues(alpha: 0.35)
              : AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: AppColors.primaryContainer.withValues(alpha: 0.18),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Icon(Icons.local_fire_department_rounded, color: color, size: 30),
    );
  }
}

class _DayCell extends StatelessWidget {
  final String label;
  final bool trained;
  final bool isRest;
  final bool isMissed;
  final bool isOverBudget;
  final bool isToday;
  final bool isFuture;
  final EdgeInsets margin;

  const _DayCell({
    required this.label,
    required this.trained,
    required this.isRest,
    required this.isMissed,
    required this.isOverBudget,
    required this.isToday,
    required this.isFuture,
    required this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final plannedTraining = !trained && !isRest && !isMissed;
    final background = trained
        ? AppColors.primaryContainer
        : isMissed
        ? AppColors.surfaceContainerHigh
        : isOverBudget
        ? Colors.orangeAccent.withValues(alpha: 0.10)
        : isRest
        ? AppColors.surfaceContainerLow
        : AppColors.primaryContainer.withValues(alpha: 0.08);
    final foreground = trained
        ? AppColors.onPrimaryFixed
        : isMissed
        ? Colors.redAccent.withValues(alpha: 0.9)
        : isOverBudget
        ? Colors.orangeAccent
        : isRest
        ? AppColors.primaryContainer.withValues(alpha: 0.75)
        : plannedTraining
        ? AppColors.primaryContainer.withValues(alpha: isFuture ? 0.5 : 0.9)
        : AppColors.onSurfaceVariant;

    final borderColor = isToday
        ? AppColors.primaryContainer.withValues(alpha: 0.8)
        : isMissed
        ? Colors.redAccent.withValues(alpha: 0.35)
        : isOverBudget
        ? Colors.orangeAccent.withValues(alpha: 0.55)
        : isRest
        ? AppColors.outlineVariant.withValues(alpha: 0.45)
        : plannedTraining && isFuture
        ? AppColors.primaryContainer.withValues(alpha: 0.16)
        : null;

    return Container(
      height: 30,
      margin: margin,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor, width: isToday ? 1.6 : 1),
      ),
      child: isRest
          ? Icon(Icons.bedtime_rounded, size: 12, color: foreground)
          : Text(
              label,
              style: TextStyle(
                color: foreground,
                fontFamily: 'Anybody',
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const _LegendItem({required this.label, required this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, size: 10, color: color)
        else
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}

class _TargetBadge extends StatelessWidget {
  final int target;

  const _TargetBadge({required this.target});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.flag_outlined,
            size: 13,
            color: AppColors.primaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            'META $target',
            style: const TextStyle(
              color: AppColors.primaryContainer,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
