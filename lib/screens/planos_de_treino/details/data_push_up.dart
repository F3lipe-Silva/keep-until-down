import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';
import '../../../models/activity_modality.dart';

// 1. INICIANTE
final TrainingPlan planPushUpBeginner = TrainingPlan(
  title: 'Flexão Iniciante',
  description:
      'Desenvolva força básica nos braços, peito e core com este programa de 4 semanas. Foco em repetições consistentes e boa forma.',
  weeks: [
    _createPushUpWeek(1, 'Fundação de Força', 3, 8, 75),
    _createPushUpWeek(2, 'Resistência Muscular', 4, 8, 60),
    _createPushUpWeek(3, 'Fortalecimento de Peito', 4, 10, 60),
    _createPushUpWeek(4, 'Consistência e Volume', 5, 10, 45),
  ],
);

// 2. INTERMEDIÁRIO
final TrainingPlan planPushUpIntermediate = TrainingPlan(
  title: 'Flexão Intermediária',
  description:
      'Aumente o volume de flexões e reduza o tempo de descanso com este programa de 6 semanas, desafiando a fadiga muscular.',
  weeks: [
    _createPushUpWeek(1, 'Consistência de Carga', 4, 12, 60),
    _createPushUpWeek(2, 'Resistência de Braços', 5, 12, 60),
    _createPushUpWeek(3, 'Eficiência Motora', 5, 14, 45),
    _createPushUpWeek(4, 'Progressão de Volume', 5, 15, 45),
    _createPushUpWeek(5, 'Hipertrofia Funcional', 6, 15, 45),
    _createPushUpWeek(6, 'Pico de Volume', 6, 18, 45),
  ],
);

// 3. AVANÇADO
final TrainingPlan planPushUpAdvanced = TrainingPlan(
  title: 'Flexão Avançada',
  description:
      'Programa implacável de 8 semanas para alta performance. Altas repetições sob fadiga e tempo de recuperação extremamente reduzido.',
  weeks: [
    _createPushUpWeek(1, 'Volume Avançado', 5, 15, 60),
    _createPushUpWeek(2, 'Resistência de Core', 5, 18, 60),
    _createPushUpWeek(3, 'Tolerância à Fadiga', 6, 18, 45),
    _createPushUpWeek(4, 'Hipertrofia Avançada', 6, 20, 45),
    _createPushUpWeek(5, 'Limiar Muscular', 6, 22, 45),
    _createPushUpWeek(6, 'Densidade de Trabalho', 7, 20, 40),
    _createPushUpWeek(7, 'Fadiga Controlada', 7, 22, 40),
    _createPushUpWeek(8, 'Resistência Máxima', 8, 20, 30),
  ],
);

Week _createPushUpWeek(
  int weekNum,
  String focus,
  int sets,
  int repCount,
  int restSeconds,
) {
  return Week(
    weekNumber: weekNum,
    focus: focus,
    workouts: [
      _pushUpSession('Dia 1 - Volume base', sets, repCount, restSeconds),
      _pushUpSession(
        'Dia 2 - Técnica perfeita',
        sets + 1,
        _atLeast(repCount - 2, 6),
        restSeconds + 15,
      ),
      _pushUpSession(
        'Dia 3 - Densidade',
        _atLeast(sets - 1, 3),
        repCount + 2,
        _atLeast(restSeconds - 15, 30),
      ),
    ],
  );
}

WorkoutSession _pushUpSession(
  String title,
  int sets,
  int repetitions,
  int restSeconds,
) {
  return WorkoutSession(
    title: title,
    modality: ActivityModality.pushUp,
    intervals: [
      WorkoutInterval(type: ActivityType.walk, durationSeconds: 120),
      ...List.generate(
        sets,
        (_) => [
          WorkoutInterval(type: ActivityType.run, repetitions: repetitions),
          WorkoutInterval(
            type: ActivityType.walk,
            durationSeconds: restSeconds,
          ),
        ],
      ).expand((items) => items),
      WorkoutInterval(type: ActivityType.walk, durationSeconds: 120),
    ],
  );
}

int _atLeast(int value, int minimum) => value < minimum ? minimum : value;
