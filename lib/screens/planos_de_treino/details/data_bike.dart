import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';
import '../../../models/activity_modality.dart';

// 1. INICIANTE
final TrainingPlan planBike = TrainingPlan(
  title: 'Cardio HIIT Ergométrica',
  description:
      'Programa de 4 semanas de alta intensidade para queima de gordura e condicionamento na bicicleta ergométrica.',
  weeks: [
    _createBikeWeek(1, 'Adaptação Aeróbica', 6, 30, 90),
    _createBikeWeek(2, 'Aceleração Kinetic', 8, 45, 75),
    _createBikeWeek(3, 'Resistência Muscular', 10, 60, 60),
    _createBikeWeek(4, 'Pico de Performance', 12, 60, 45),
  ],
);

// 2. INTERMEDIÁRIO
final TrainingPlan planBikeIntermediate = TrainingPlan(
  title: 'HIIT Intermediário Ergométrica',
  description:
      'Programa de 6 semanas desafiando o limiar de lactato com intervalos de potência estendida e menor tempo de recuperação.',
  weeks: [
    _createBikeWeek(1, 'Lactato Base', 6, 60, 60),
    _createBikeWeek(2, 'Limite Cardiovascular', 8, 60, 60),
    _createBikeWeek(3, 'Capacidade Anaeróbica', 8, 75, 45),
    _createBikeWeek(4, 'Eficiência Cinética', 10, 75, 45),
    _createBikeWeek(5, 'Sprint de Potência', 10, 90, 30),
    _createBikeWeek(6, 'Supercompensação', 12, 90, 30),
  ],
);

// 3. AVANÇADO
final TrainingPlan planBikeAdvanced = TrainingPlan(
  title: 'Power Endurance Ergométrica',
  description:
      'Programa de 8 semanas de alta potência e resistência extrema. Intervalos longos com mínima recuperação ativa para atletas.',
  weeks: [
    _createBikeWeek(1, 'Poder Aeróbico', 8, 90, 30),
    _createBikeWeek(2, 'Consistência Explosiva', 10, 90, 30),
    _createBikeWeek(3, 'Resistência de Limiar', 8, 120, 30),
    _createBikeWeek(4, 'Super Limiar', 10, 120, 30),
    _createBikeWeek(5, 'VO2 Max Boost', 8, 150, 45),
    _createBikeWeek(6, 'Pico de Potência', 10, 150, 45),
    _createBikeWeek(7, 'Fadiga Extrema', 8, 180, 60),
    _createBikeWeek(8, 'Power Endurance Máximo', 10, 180, 60),
  ],
);

Week _createBikeWeek(
  int weekNum,
  String focus,
  int repetitions,
  int fastTime,
  int slowTime,
) {
  return Week(
    weekNumber: weekNum,
    focus: focus,
    workouts: [
      _bikeSession('Dia 1 - Base e técnica', repetitions, fastTime, slowTime),
      _bikeSession(
        'Dia 2 - Potência e cadência',
        _atLeast(repetitions - 2, 4),
        _atLeast((fastTime * 3) ~/ 4, 30),
        _atLeast(slowTime - 15, 30),
      ),
      _bikeSession(
        'Dia 3 - Resistência contínua',
        _atLeast(repetitions ~/ 2, 3),
        fastTime + (fastTime ~/ 2),
        slowTime + 15,
      ),
    ],
  );
}

WorkoutSession _bikeSession(
  String title,
  int repetitions,
  int workSeconds,
  int recoverySeconds,
) {
  return WorkoutSession(
    title: title,
    modality: ActivityModality.stationaryBike,
    intervals: [
      WorkoutInterval(type: ActivityType.walk, durationSeconds: 300),
      ...List.generate(
        repetitions,
        (_) => [
          WorkoutInterval(type: ActivityType.run, durationSeconds: workSeconds),
          WorkoutInterval(
            type: ActivityType.walk,
            durationSeconds: recoverySeconds,
          ),
        ],
      ).expand((items) => items),
      WorkoutInterval(type: ActivityType.walk, durationSeconds: 300),
    ],
  );
}

int _atLeast(int value, int minimum) => value < minimum ? minimum : value;
