import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/training_plan.dart';
import 'package:keepuntildown/models/activity_modality.dart';
import 'package:keepuntildown/models/workout_interval.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/data_5km.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/data_run_5km.dart';
import 'package:keepuntildown/screens/rotina/cardio_plan_helper.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/data_bike.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/data_jump_rope.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/data_plank.dart';
import 'package:keepuntildown/screens/planos_de_treino/details/data_push_up.dart';

String _sessionSignature(WorkoutSession session) {
  return session.intervals
      .map(
        (interval) => [
          interval.type.name,
          interval.durationSeconds,
          interval.distanceKm,
          interval.repetitions,
          interval.targetSpeedKph,
          interval.targetInclinePercent,
        ].join('|'),
      )
      .join(';');
}

void _expectDistinctWeeklySessions(TrainingPlan plan) {
  for (final week in plan.weeks) {
    expect(
      week.workouts.length,
      3,
      reason: '${plan.title} semana ${week.weekNumber}',
    );
    expect(
      week.workouts.map(_sessionSignature).toSet().length,
      3,
      reason:
          '${plan.title} semana ${week.weekNumber} deve ter 3 estímulos diferentes',
    );
  }
}

void main() {
  test(
    'corrida e esteira têm planos independentes e históricos distinguíveis',
    () {
      expect(plan5kmCorrida.title, '5km Training Plan');
      expect(plan5kmCorrida.title, isNot(plan5km.title));
      expect(plan5kmCorrida.weeks.length, 8);
      _expectDistinctWeeklySessions(plan5kmCorrida);
      expect(
        plan5kmCorrida.weeks
            .expand((week) => week.workouts)
            .every(
              (session) =>
                  session.modality == ActivityModality.run &&
                  session.intervals.every((step) => !step.hasTreadmillTarget),
            ),
        isTrue,
      );
      expect(plan5kmCorrida.weeks.first.workouts.first.title, 'Dia 1 - 5km');
      expect(
        plan5kmCorrida.weeks.last.workouts.last.intervals.any(
          (step) => step.distanceKm == 5,
        ),
        isTrue,
      );
      expect(getPlansForCardioType('run').single.plan, same(plan5kmCorrida));
      expect(getPlansForCardioType('treadmill').single.plan, same(plan5km));
      expect(findPlanByTitle(plan5kmCorrida.title)?.plan, same(plan5kmCorrida));
      expect(findPlanByTitle(plan5km.title)?.plan, same(plan5km));
    },
  );

  test('5 km treadmill plan has 8 progressive weeks and treadmill targets', () {
    expect(plan5km.weeks.length, 8);
    _expectDistinctWeeklySessions(plan5km);

    expect(
      plan5km.weeks
          .expand((w) => w.workouts)
          .every((s) => s.modality == ActivityModality.treadmill),
      isTrue,
    );

    final intervals = plan5km.weeks
        .expand((week) => week.workouts)
        .expand((session) => session.intervals)
        .toList();
    expect(intervals.every((interval) => interval.hasTreadmillTarget), isTrue);
    expect(intervals.every((interval) => interval.targetSpeedKph! > 0), isTrue);

    final finalSession = plan5km.weeks.last.workouts.last;
    final challenge = finalSession.intervals.firstWhere(
      (interval) => interval.distanceKm == 5.0,
    );
    expect(challenge.targetSpeedKph, 7.2);
    expect(challenge.plannedDurationSeconds, greaterThan(0));
  });

  test('all cardio plans use three distinct sessions per week', () {
    final plans = <TrainingPlan>[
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

    for (final plan in plans) {
      _expectDistinctWeeklySessions(plan);
    }
  });

  test('push-up plans keep repetition targets within a usable range', () {
    final plans = [
      planPushUpBeginner,
      planPushUpIntermediate,
      planPushUpAdvanced,
    ];
    final repetitionTargets = plans
        .expand((plan) => plan.weeks)
        .expand((week) => week.workouts)
        .expand((session) => session.intervals)
        .where((interval) => interval.repetitions != null)
        .map((interval) => interval.repetitions!)
        .toList();

    expect(repetitionTargets, isNotEmpty);
    expect(
      repetitionTargets.reduce((a, b) => a > b ? a : b),
      lessThanOrEqualTo(24),
    );
    expect(
      repetitionTargets.reduce((a, b) => a < b ? a : b),
      greaterThanOrEqualTo(6),
    );
  });

  test('treadmill interval calculates pace and estimated distance', () {
    final interval = WorkoutInterval(
      type: ActivityType.run,
      durationSeconds: 600,
      targetSpeedKph: 7.5,
      targetInclinePercent: 1.0,
    );

    expect(interval.targetPaceMinPerKm, closeTo(8.0, 0.001));
    expect(interval.estimatedDistanceKm, closeTo(1.25, 0.001));
    expect(interval.plannedDurationSeconds, 600);
  });
}
