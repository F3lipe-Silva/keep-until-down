import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';
import '../../../models/activity_modality.dart';

// 1. INICIANTE
final TrainingPlan planPlankBeginner = TrainingPlan(
  title: 'Prancha Iniciante',
  description: 'Fortaleça seu core com este programa de 4 semanas. Focado na base estrutural da prancha com intervalos acessíveis.',
  weeks: [
    _createPlankWeek(1, 'Estabilidade Inicial', 4, 20, 40),
    _createPlankWeek(2, 'Fundação Sólida', 5, 25, 35),
    _createPlankWeek(3, 'Resistência Core', 6, 30, 30),
    _createPlankWeek(4, 'Progressão Estática', 6, 35, 25),
  ],
);

// 2. INTERMEDIÁRIO
final TrainingPlan planPlankIntermediate = TrainingPlan(
  title: 'Prancha Intermediária',
  description: 'Desafie sua estabilidade abdominal com este programa de 6 semanas, aumentando o tempo de prancha e reduzindo a recuperação.',
  weeks: [
    _createPlankWeek(1, 'Consistência Abdominal', 6, 45, 30),
    _createPlankWeek(2, 'Resistência Muscular', 6, 50, 30),
    _createPlankWeek(3, 'Fortalecimento Lombar', 7, 55, 25),
    _createPlankWeek(4, 'Limiar Isométrico', 7, 60, 25),
    _createPlankWeek(5, 'Resistência de Core', 8, 60, 20),
    _createPlankWeek(6, 'Pico de Performance', 8, 65, 20),
  ],
);

// 3. AVANÇADO
final TrainingPlan planPlankAdvanced = TrainingPlan(
  title: 'Prancha Avançada',
  description: 'Programa implacável de 8 semanas para atletas. Tiros longos de prancha com tempo de recuperação extremamente curto.',
  weeks: [
    _createPlankWeek(1, 'Poder Isométrico', 6, 75, 20),
    _createPlankWeek(2, 'Estabilidade Absoluta', 6, 80, 20),
    _createPlankWeek(3, 'Fadiga Muscular', 7, 90, 20),
    _createPlankWeek(4, 'Super Limiar core', 7, 100, 20),
    _createPlankWeek(5, 'Desafio de Aço', 6, 110, 15),
    _createPlankWeek(6, 'Core Blindado', 6, 120, 15),
    _createPlankWeek(7, 'Fadiga Extrema', 7, 120, 15),
    _createPlankWeek(8, 'Prancha Suprema', 8, 120, 15),
  ],
);

Week _createPlankWeek(int weekNum, String focus, int repetitions, int fastTime, int slowTime) {
  final intervals = [
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 60), // Alongamento/Aquecimento
    ...List.generate(repetitions, (i) => [
      WorkoutInterval(type: ActivityType.run, durationSeconds: fastTime), // Prancha
      if (slowTime > 0) WorkoutInterval(type: ActivityType.walk, durationSeconds: slowTime), // Descanso
    ]).expand((i) => i),
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 60), // Alongamento final
  ];

  return Week(
    weekNumber: weekNum,
    focus: focus,
    workouts: [
      WorkoutSession(title: 'Dia 1 - Prancha', intervals: intervals, modality: ActivityModality.plank),
      WorkoutSession(title: 'Dia 2 - Prancha', intervals: intervals, modality: ActivityModality.plank),
      WorkoutSession(title: 'Dia 3 - Prancha', intervals: intervals, modality: ActivityModality.plank),
    ],
  );
}
