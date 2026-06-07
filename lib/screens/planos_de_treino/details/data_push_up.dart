import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';
import '../../../models/activity_modality.dart';

// 1. INICIANTE
final TrainingPlan planPushUpBeginner = TrainingPlan(
  title: 'Flexão Iniciante',
  description: 'Desenvolva força básica nos braços, peito e core com este programa de 4 semanas. Foco em repetições consistentes e boa forma.',
  weeks: [
    _createPushUpWeek(1, 'Fundação de Força', 4, 20, 60),
    _createPushUpWeek(2, 'Resistência Muscular', 5, 25, 45),
    _createPushUpWeek(3, 'Fortalecimento de Peito', 6, 30, 45),
    _createPushUpWeek(4, 'Consistência e Volume', 6, 35, 30),
  ],
);

// 2. INTERMEDIÁRIO
final TrainingPlan planPushUpIntermediate = TrainingPlan(
  title: 'Flexão Intermediária',
  description: 'Aumente o volume de flexões e reduza o tempo de descanso com este programa de 6 semanas, desafiando a fadiga muscular.',
  weeks: [
    _createPushUpWeek(1, 'Consistência de Carga', 6, 40, 45),
    _createPushUpWeek(2, 'Resistência de Braços', 6, 45, 45),
    _createPushUpWeek(3, 'Eficiência Motora', 7, 45, 30),
    _createPushUpWeek(4, 'Progressão Isométrica', 7, 50, 30),
    _createPushUpWeek(5, 'Hipertrofia Funcional', 8, 50, 25),
    _createPushUpWeek(6, 'Pico de Volume', 8, 55, 20),
  ],
);

// 3. AVANÇADO
final TrainingPlan planPushUpAdvanced = TrainingPlan(
  title: 'Flexão Avançada',
  description: 'Programa implacável de 8 semanas para alta performance. Altas repetições sob fadiga e tempo de recuperação extremamente reduzido.',
  weeks: [
    _createPushUpWeek(1, 'Volume Explosivo', 6, 60, 30),
    _createPushUpWeek(2, 'Resistência de Core', 6, 60, 25),
    _createPushUpWeek(3, 'Tolerância à Fadiga', 7, 75, 25),
    _createPushUpWeek(4, 'Hipertrofia Avançada', 7, 75, 20),
    _createPushUpWeek(5, 'Limiar Muscular', 8, 90, 20),
    _createPushUpWeek(6, 'Super Sets', 8, 90, 15),
    _createPushUpWeek(7, 'Fadiga Extrema', 9, 105, 15),
    _createPushUpWeek(8, 'Resistência Inquebrável', 10, 120, 15),
  ],
);

Week _createPushUpWeek(int weekNum, String focus, int sets, int repCount, int restSeconds) {
  final intervals = [
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 120), // Aquecimento
    ...List.generate(sets, (i) => [
      WorkoutInterval(type: ActivityType.run, repetitions: repCount), // Flexões (quantidade)
      if (restSeconds > 0) WorkoutInterval(type: ActivityType.walk, durationSeconds: restSeconds), // Descanso
    ]).expand((i) => i),
    WorkoutInterval(type: ActivityType.walk, durationSeconds: 120), // Desaquecimento
  ];

  return Week(
    weekNumber: weekNum,
    focus: focus,
    workouts: [
      WorkoutSession(title: 'Dia 1 - Flexão', intervals: intervals, modality: ActivityModality.pushUp),
      WorkoutSession(title: 'Dia 2 - Flexão', intervals: intervals, modality: ActivityModality.pushUp),
      WorkoutSession(title: 'Dia 3 - Flexão', intervals: intervals, modality: ActivityModality.pushUp),
    ],
  );
}
