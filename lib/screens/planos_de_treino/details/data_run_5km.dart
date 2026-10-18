import '../../../models/activity_modality.dart';
import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';

/// Outdoor running uses time and GPS distance, with no treadmill settings.
/// Keep the original title and session names so older running progress remains
/// associated with this plan after the treadmill plan was added.
final TrainingPlan plan5kmCorrida = TrainingPlan(
  title: '5km Training Plan',
  description:
      'Fundação 5 km: oito semanas para ganhar resistência na rua ou na pista, com três treinos variados por semana. Distâncias são acompanhadas pelo GPS.',
  weeks: [
    _week(1, 'Adaptação: correr sem perder o fôlego', [
      _interval(1, 6, 60, 120),
      _interval(2, 5, 90, 120),
      _steady(3, 600),
    ]),
    _week(2, 'Construir base aeróbica e aumentar o tempo correndo', [
      _interval(1, 6, 90, 90),
      _interval(2, 5, 120, 90),
      _steady(3, 840),
    ]),
    _week(3, 'Sustentar a corrida por mais tempo', [
      _interval(1, 4, 240, 90),
      _interval(2, 6, 150, 60),
      _steady(3, 1080),
    ]),
    _week(4, 'Consolidar 20–25 minutos de corrida', [
      _interval(1, 3, 420, 90),
      _interval(2, 5, 240, 60),
      _steady(3, 1500),
    ]),
    _week(5, 'Mais resistência e os primeiros 3,5 km contínuos', [
      _interval(1, 3, 480, 90),
      _steady(2, 1680),
      _distance(3, 3.5),
    ]),
    _week(6, 'Aproximar-se dos 4 km em ritmo confortável', [
      _interval(1, 3, 600, 90),
      _steady(2, 1800),
      _distance(3, 4.0),
    ]),
    _week(7, 'Ganhar confiança até 4,5 km', [
      _steady(1, 2100),
      _interval(2, 4, 360, 60),
      _distance(3, 4.5),
    ]),
    _week(8, 'Reduzir o volume e completar os 5 km', [
      _interval(1, 4, 240, 90),
      _steady(2, 1200),
      _distance(3, 5.0),
    ]),
  ],
);

Week _week(int number, String focus, List<WorkoutSession> sessions) =>
    Week(weekNumber: number, focus: focus, workouts: sessions);

WorkoutSession _interval(int day, int repeats, int run, int recovery) =>
    WorkoutSession(
      title: 'Dia $day - 5km',
      modality: ActivityModality.run,
      intervals: [
        _warmup(),
        for (var i = 0; i < repeats; i++) ...[
          WorkoutInterval(type: ActivityType.run, durationSeconds: run),
          if (i < repeats - 1)
            WorkoutInterval(type: ActivityType.walk, durationSeconds: recovery),
        ],
        _cooldown(),
      ],
    );

WorkoutSession _steady(int day, int seconds) => WorkoutSession(
  title: 'Dia $day - 5km',
  modality: ActivityModality.run,
  intervals: [
    _warmup(),
    WorkoutInterval(type: ActivityType.run, durationSeconds: seconds),
    _cooldown(),
  ],
);

WorkoutSession _distance(int day, double km) => WorkoutSession(
  title: 'Dia $day - 5km',
  modality: ActivityModality.run,
  intervals: [
    _warmup(),
    WorkoutInterval(type: ActivityType.run, distanceKm: km),
    _cooldown(),
  ],
);

WorkoutInterval _warmup() =>
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 300);

WorkoutInterval _cooldown() =>
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 300);
