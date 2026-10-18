import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';
import '../../../models/activity_modality.dart';

final TrainingPlan plan5km = TrainingPlan(
  title: '5 km na Esteira',
  description:
      'Plano progressivo de 8 semanas com 3 sessões diferentes por semana. A tela do treino informa velocidade em km/h, inclinação e o próximo ajuste da esteira.',
  weeks: [
    Week(
      weekNumber: 1,
      focus: 'Adaptação à esteira e ritmo confortável',
      workouts: [
        _intervalSession(
          'Dia 1 - Adaptação',
          repeats: 6,
          runSeconds: 60,
          recoverySeconds: 90,
          runSpeed: 6.4,
        ),
        _intervalSession(
          'Dia 2 - Ritmo leve',
          repeats: 5,
          runSeconds: 120,
          recoverySeconds: 90,
          runSpeed: 6.5,
        ),
        _intervalSession(
          'Dia 3 - Blocos longos',
          repeats: 3,
          runSeconds: 240,
          recoverySeconds: 120,
          runSpeed: 6.2,
        ),
      ],
    ),
    Week(
      weekNumber: 2,
      focus: 'Aumentar o tempo correndo sem acelerar demais',
      workouts: [
        _intervalSession(
          'Dia 1 - Base aeróbica',
          repeats: 5,
          runSeconds: 180,
          recoverySeconds: 90,
          runSpeed: 6.5,
        ),
        _intervalSession(
          'Dia 2 - Intervalos curtos',
          repeats: 7,
          runSeconds: 90,
          recoverySeconds: 60,
          runSpeed: 7.0,
        ),
        _steadySession(
          'Dia 3 - Contínuo controlado',
          runSeconds: 900,
          runSpeed: 6.3,
        ),
      ],
    ),
    Week(
      weekNumber: 3,
      focus: 'Consolidar 20 a 25 minutos de trabalho principal',
      workouts: [
        _intervalSession(
          'Dia 1 - Blocos de 5 min',
          repeats: 4,
          runSeconds: 300,
          recoverySeconds: 90,
          runSpeed: 6.6,
        ),
        _intervalSession(
          'Dia 2 - Velocidade controlada',
          repeats: 6,
          runSeconds: 120,
          recoverySeconds: 60,
          runSpeed: 7.3,
        ),
        _steadySession(
          'Dia 3 - Contínuo leve',
          runSeconds: 1200,
          runSpeed: 6.5,
        ),
      ],
    ),
    Week(
      weekNumber: 4,
      focus: 'Ganhar resistência e sustentar ritmo por mais tempo',
      workouts: [
        _intervalSession(
          'Dia 1 - Blocos de 7 min',
          repeats: 3,
          runSeconds: 420,
          recoverySeconds: 90,
          runSpeed: 6.8,
        ),
        _intervalSession(
          'Dia 2 - Intervalos de ritmo',
          repeats: 5,
          runSeconds: 180,
          recoverySeconds: 75,
          runSpeed: 7.5,
        ),
        _steadySession(
          'Dia 3 - Contínuo 25 min',
          runSeconds: 1500,
          runSpeed: 6.6,
        ),
      ],
    ),
    Week(
      weekNumber: 5,
      focus: 'Aproximar o treino contínuo de 4 km',
      workouts: [
        _intervalSession(
          'Dia 1 - Blocos de 10 min',
          repeats: 2,
          runSeconds: 600,
          recoverySeconds: 120,
          runSpeed: 7.0,
        ),
        _intervalSession(
          'Dia 2 - Ritmo forte',
          repeats: 5,
          runSeconds: 240,
          recoverySeconds: 75,
          runSpeed: 7.7,
        ),
        _distanceSession(
          'Dia 3 - 4 km controlados',
          distanceKm: 4.0,
          runSpeed: 6.8,
        ),
      ],
    ),
    Week(
      weekNumber: 6,
      focus: 'Sustentar corrida contínua e melhorar economia de ritmo',
      workouts: [
        _steadySession(
          'Dia 1 - Contínuo 30 min',
          runSeconds: 1800,
          runSpeed: 6.9,
        ),
        _intervalSession(
          'Dia 2 - Intervalos de 5 min',
          repeats: 4,
          runSeconds: 300,
          recoverySeconds: 60,
          runSpeed: 7.8,
        ),
        _distanceSession(
          'Dia 3 - 4,5 km progressivos',
          distanceKm: 4.5,
          runSpeed: 7.0,
        ),
      ],
    ),
    Week(
      weekNumber: 7,
      focus: 'Preparação específica para completar 5 km',
      workouts: [
        _distanceSession(
          'Dia 1 - 4 km confortável',
          distanceKm: 4.0,
          runSpeed: 7.0,
        ),
        _intervalSession(
          'Dia 2 - Ritmo de prova',
          repeats: 5,
          runSeconds: 240,
          recoverySeconds: 60,
          runSpeed: 8.0,
        ),
        _distanceSession(
          'Dia 3 - 4,8 km contínuos',
          distanceKm: 4.8,
          runSpeed: 7.1,
        ),
      ],
    ),
    Week(
      weekNumber: 8,
      focus: 'Redução de volume e teste final de 5 km',
      workouts: [
        _intervalSession(
          'Dia 1 - Ativação',
          repeats: 4,
          runSeconds: 180,
          recoverySeconds: 90,
          runSpeed: 7.5,
        ),
        _steadySession('Dia 2 - Corrida leve', runSeconds: 1200, runSpeed: 6.7),
        _distanceSession(
          'Dia 3 - Desafio 5 km',
          distanceKm: 5.0,
          runSpeed: 7.2,
          incline: 0.5,
        ),
      ],
    ),
  ],
);

WorkoutSession _intervalSession(
  String title, {
  required int repeats,
  required int runSeconds,
  required int recoverySeconds,
  required double runSpeed,
}) {
  return WorkoutSession(
    title: title,
    modality: ActivityModality.treadmill,
    intervals: [
      _warmup(),
      ...List.generate(
        repeats,
        (_) => [
          WorkoutInterval(
            type: ActivityType.run,
            durationSeconds: runSeconds,
            targetSpeedKph: runSpeed,
            targetInclinePercent: 1.0,
            cue:
                'Corrida controlada. Ajuste a velocidade se a técnica começar a piorar.',
          ),
          WorkoutInterval(
            type: ActivityType.walk,
            durationSeconds: recoverySeconds,
            targetSpeedKph: 5.0,
            targetInclinePercent: 0.5,
            cue: 'Recupere a respiração sem parar completamente.',
          ),
        ],
      ).expand((items) => items),
      _cooldown(),
    ],
  );
}

WorkoutSession _steadySession(
  String title, {
  required int runSeconds,
  required double runSpeed,
}) {
  return WorkoutSession(
    title: title,
    modality: ActivityModality.treadmill,
    intervals: [
      _warmup(),
      WorkoutInterval(
        type: ActivityType.run,
        durationSeconds: runSeconds,
        targetSpeedKph: runSpeed,
        targetInclinePercent: 1.0,
        cue:
            'Mantenha um ritmo em que você consiga sustentar a corrida até o fim.',
      ),
      _cooldown(),
    ],
  );
}

WorkoutSession _distanceSession(
  String title, {
  required double distanceKm,
  required double runSpeed,
  double incline = 1.0,
}) {
  return WorkoutSession(
    title: title,
    modality: ActivityModality.treadmill,
    intervals: [
      _warmup(),
      WorkoutInterval(
        type: ActivityType.run,
        distanceKm: distanceKm,
        targetSpeedKph: runSpeed,
        targetInclinePercent: incline,
        cue:
            'Use o painel da esteira como referência. O app calcula uma distância estimada durante o treino.',
      ),
      _cooldown(),
    ],
  );
}

WorkoutInterval _warmup() => WorkoutInterval(
  type: ActivityType.walk,
  durationSeconds: 300,
  targetSpeedKph: 5.0,
  targetInclinePercent: 0.5,
  cue: 'Aquecimento progressivo.',
);

WorkoutInterval _cooldown() => WorkoutInterval(
  type: ActivityType.walk,
  durationSeconds: 300,
  targetSpeedKph: 4.5,
  targetInclinePercent: 0.0,
  cue: 'Reduza o ritmo gradualmente.',
);
