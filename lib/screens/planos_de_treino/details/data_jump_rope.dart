import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';
import '../../../models/activity_modality.dart';

// 1. INICIANTE
final TrainingPlan planJumpRopeBeginner = TrainingPlan(
  title: 'Pular Corda Iniciante',
  description: 'Construa sua coordenação, ritmo e resistência cardiovascular básica com este programa de 4 semanas. Perfeito para quem está começando.',
  weeks: [
    _createJumpRopeWeek(1, 'Ritmo Inicial', 5, 30, 60),
    _createJumpRopeWeek(2, 'Coordenação e Consistência', 6, 30, 45),
    _createJumpRopeWeek(3, 'Resistência Básica', 8, 45, 45),
    _createJumpRopeWeek(4, 'Progressão de Tempo', 8, 45, 30),
  ],
);

// 2. INTERMEDIÁRIO
final TrainingPlan planJumpRopeIntermediate = TrainingPlan(
  title: 'Pular Corda Intermediário',
  description: 'Aumente a intensidade e o ritmo dos seus saltos com este programa de 6 semanas, reduzindo o tempo de descanso e adicionando variações de ritmo.',
  weeks: [
    _createJumpRopeWeek(1, 'Volume de Saltos', 6, 60, 45),
    _createJumpRopeWeek(2, 'Resistência Cinética', 8, 60, 45),
    _createJumpRopeWeek(3, 'Eficiência de Ritmo', 8, 75, 30),
    _createJumpRopeWeek(4, 'Queima de Gordura', 10, 75, 30),
    _createJumpRopeWeek(5, 'Limiar Cardíaco', 8, 90, 30),
    _createJumpRopeWeek(6, 'Resistência Muscular', 10, 90, 30),
  ],
);

// 3. AVANÇADO
final TrainingPlan planJumpRopeAdvanced = TrainingPlan(
  title: 'Pular Corda Avançado',
  description: 'Programa implacável de 8 semanas com foco em alta intensidade (HIIT), resistência extrema e velocidade para atletas experientes.',
  weeks: [
    _createJumpRopeWeek(1, 'Capacidade Aeróbica', 8, 120, 30),
    _createJumpRopeWeek(2, 'Potência e Velocidade', 10, 120, 30),
    _createJumpRopeWeek(3, 'Limiar de Lactato', 8, 150, 30),
    _createJumpRopeWeek(4, 'Foco e Coordenação', 10, 150, 30),
    _createJumpRopeWeek(5, 'VO2 Max Boost', 8, 180, 45),
    _createJumpRopeWeek(6, 'Resistência de Elite', 10, 180, 45),
    _createJumpRopeWeek(7, 'Volume Extremo', 8, 240, 60),
    _createJumpRopeWeek(8, 'Desafio Inquebrável', 10, 240, 60),
  ],
);

Week _createJumpRopeWeek(int weekNum, String focus, int repetitions, int fastTime, int slowTime) {
  final intervals = [
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 120), // Aquecimento
    ...List.generate(repetitions, (i) => [
      WorkoutInterval(type: ActivityType.run, durationSeconds: fastTime), // Salto
      if (slowTime > 0) WorkoutInterval(type: ActivityType.walk, durationSeconds: slowTime), // Descanso
    ]).expand((i) => i),
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 120), // Desaquecimento
  ];

  return Week(
    weekNumber: weekNum,
    focus: focus,
    workouts: [
      WorkoutSession(title: 'Dia 1 - Pular Corda', intervals: intervals, modality: ActivityModality.jumpRope),
      WorkoutSession(title: 'Dia 2 - Pular Corda', intervals: intervals, modality: ActivityModality.jumpRope),
      WorkoutSession(title: 'Dia 3 - Pular Corda', intervals: intervals, modality: ActivityModality.jumpRope),
    ],
  );
}
