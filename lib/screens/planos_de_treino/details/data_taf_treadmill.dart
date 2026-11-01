import '../../../models/activity_modality.dart';
import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';

/// Long treadmill preparation for the TAF 12-minute run (3 km in 12 min =
/// 15 km/h). Every session is capped at 30 minutes including warm-up and
/// cool-down, and no incline is programmed.
final TrainingPlan planTafTreadmill = TrainingPlan(
  title: 'TAF na Esteira',
  description:
      'Plano de 24 semanas para chegar aos 3 km em 12 min (15 km/h) no TAF. Três sessões por semana, todas com no máximo 30 minutos, sem inclinação.',
  weeks: [
    for (var index = 0; index < _tafWeeks.length; index++)
      _buildWeek(index + 1, _tafWeeks[index]),
  ],
);

class _TafWeekSpec {
  const _TafWeekSpec({
    required this.focus,
    required this.speedKph,
    required this.speedRepeats,
    required this.speedSeconds,
    required this.speedRecoverySeconds,
    required this.tempoKph,
    required this.tempoSeconds,
    required this.testKph,
  });

  final String focus;
  final double speedKph;
  final int speedRepeats;
  final int speedSeconds;
  final int speedRecoverySeconds;
  final double tempoKph;
  final int tempoSeconds;
  final double testKph;
}

const List<_TafWeekSpec> _tafWeeks = [
  _TafWeekSpec(
    focus: 'Adaptação: criar base e ritmo confortável',
    speedKph: 10.0,
    speedRepeats: 10,
    speedSeconds: 60,
    speedRecoverySeconds: 60,
    tempoKph: 8.0,
    tempoSeconds: 720,
    testKph: 8.5,
  ),
  _TafWeekSpec(
    focus: 'Sustentar mais tempo sem perder a técnica',
    speedKph: 10.5,
    speedRepeats: 10,
    speedSeconds: 60,
    speedRecoverySeconds: 60,
    tempoKph: 8.2,
    tempoSeconds: 840,
    testKph: 8.7,
  ),
  _TafWeekSpec(
    focus: 'Primeiros intervalos mais longos',
    speedKph: 11.0,
    speedRepeats: 8,
    speedSeconds: 90,
    speedRecoverySeconds: 60,
    tempoKph: 8.4,
    tempoSeconds: 900,
    testKph: 8.9,
  ),
  _TafWeekSpec(
    focus: 'Ganhar resistência no ritmo contínuo',
    speedKph: 11.5,
    speedRepeats: 8,
    speedSeconds: 90,
    speedRecoverySeconds: 60,
    tempoKph: 8.6,
    tempoSeconds: 960,
    testKph: 9.1,
  ),
  _TafWeekSpec(
    focus: 'Aumentar a velocidade média',
    speedKph: 12.0,
    speedRepeats: 6,
    speedSeconds: 120,
    speedRecoverySeconds: 60,
    tempoKph: 8.8,
    tempoSeconds: 1020,
    testKph: 9.3,
  ),
  _TafWeekSpec(
    focus: 'Consolidar 18 min de tempo contínuo',
    speedKph: 12.5,
    speedRepeats: 6,
    speedSeconds: 120,
    speedRecoverySeconds: 60,
    tempoKph: 9.0,
    tempoSeconds: 1080,
    testKph: 9.5,
  ),
  _TafWeekSpec(
    focus: 'Velocidade e controle respiratório',
    speedKph: 13.0,
    speedRepeats: 5,
    speedSeconds: 150,
    speedRecoverySeconds: 60,
    tempoKph: 9.2,
    tempoSeconds: 1140,
    testKph: 9.7,
  ),
  _TafWeekSpec(
    focus: 'Fechar a base com 20 min contínuos',
    speedKph: 13.5,
    speedRepeats: 5,
    speedSeconds: 150,
    speedRecoverySeconds: 60,
    tempoKph: 9.4,
    tempoSeconds: 1200,
    testKph: 10.0,
  ),
  _TafWeekSpec(
    focus: 'Introduzir estímulos acima do ritmo de prova',
    speedKph: 14.0,
    speedRepeats: 4,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 9.6,
    tempoSeconds: 1200,
    testKph: 10.2,
  ),
  _TafWeekSpec(
    focus: 'Mais volume nos intervalos',
    speedKph: 14.0,
    speedRepeats: 5,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 9.8,
    tempoSeconds: 1200,
    testKph: 10.4,
  ),
  _TafWeekSpec(
    focus: 'Sustentar 14 km/h em blocos',
    speedKph: 14.5,
    speedRepeats: 4,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 10.0,
    tempoSeconds: 1200,
    testKph: 10.6,
  ),
  _TafWeekSpec(
    focus: 'Blocos de 3 min com recuperação curta',
    speedKph: 14.5,
    speedRepeats: 5,
    speedSeconds: 180,
    speedRecoverySeconds: 75,
    tempoKph: 10.2,
    tempoSeconds: 1200,
    testKph: 10.8,
  ),
  _TafWeekSpec(
    focus: 'Aproximar da velocidade alvo do TAF',
    speedKph: 15.0,
    speedRepeats: 4,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 10.4,
    tempoSeconds: 1080,
    testKph: 11.0,
  ),
  _TafWeekSpec(
    focus: 'Cinco blocos a 15 km/h',
    speedKph: 15.0,
    speedRepeats: 5,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 10.6,
    tempoSeconds: 1080,
    testKph: 11.3,
  ),
  _TafWeekSpec(
    focus: 'Consolidar o ritmo de prova',
    speedKph: 15.5,
    speedRepeats: 4,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 10.8,
    tempoSeconds: 1080,
    testKph: 11.6,
  ),
  _TafWeekSpec(
    focus: 'Simulado em 12 km/h',
    speedKph: 15.5,
    speedRepeats: 5,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 11.0,
    tempoSeconds: 1080,
    testKph: 12.0,
  ),
  _TafWeekSpec(
    focus: 'Intervalos a 16 km/h',
    speedKph: 16.0,
    speedRepeats: 4,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 11.3,
    tempoSeconds: 960,
    testKph: 12.3,
  ),
  _TafWeekSpec(
    focus: 'Resistência específica para o teste',
    speedKph: 16.0,
    speedRepeats: 5,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 11.6,
    tempoSeconds: 960,
    testKph: 12.6,
  ),
  _TafWeekSpec(
    focus: 'Ritmo de prova mais forte',
    speedKph: 16.5,
    speedRepeats: 5,
    speedSeconds: 180,
    speedRecoverySeconds: 60,
    tempoKph: 11.9,
    tempoSeconds: 900,
    testKph: 12.9,
  ),
  _TafWeekSpec(
    focus: 'Blocos de 4 min a 16,5 km/h',
    speedKph: 16.5,
    speedRepeats: 4,
    speedSeconds: 240,
    speedRecoverySeconds: 60,
    tempoKph: 12.2,
    tempoSeconds: 900,
    testKph: 13.2,
  ),
  _TafWeekSpec(
    focus: 'Simulado em 13,5 km/h',
    speedKph: 17.0,
    speedRepeats: 4,
    speedSeconds: 240,
    speedRecoverySeconds: 60,
    tempoKph: 12.5,
    tempoSeconds: 840,
    testKph: 13.5,
  ),
  _TafWeekSpec(
    focus: 'Polimento da velocidade',
    speedKph: 17.0,
    speedRepeats: 4,
    speedSeconds: 240,
    speedRecoverySeconds: 45,
    tempoKph: 12.8,
    tempoSeconds: 780,
    testKph: 13.8,
  ),
  _TafWeekSpec(
    focus: 'Últimos ajustes antes do teste',
    speedKph: 17.5,
    speedRepeats: 4,
    speedSeconds: 240,
    speedRecoverySeconds: 45,
    tempoKph: 13.0,
    tempoSeconds: 720,
    testKph: 14.2,
  ),
  _TafWeekSpec(
    focus: 'Teste TAF: 3 km em 12 min (15 km/h)',
    speedKph: 18.0,
    speedRepeats: 3,
    speedSeconds: 300,
    speedRecoverySeconds: 60,
    tempoKph: 13.2,
    tempoSeconds: 600,
    testKph: 15.0,
  ),
];

Week _buildWeek(int number, _TafWeekSpec spec) {
  return Week(
    weekNumber: number,
    focus: spec.focus,
    workouts: [
      _speedSession(spec),
      _tempoSession(spec),
      _testSession(spec, isFinal: number == _tafWeeks.length),
    ],
  );
}

WorkoutSession _speedSession(_TafWeekSpec spec) {
  return WorkoutSession(
    title: 'Dia 1 - Intervalado de velocidade',
    modality: ActivityModality.treadmill,
    intervals: [
      _warmup(),
      ...List.generate(
        spec.speedRepeats,
        (index) => [
          WorkoutInterval(
            type: ActivityType.run,
            durationSeconds: spec.speedSeconds,
            targetSpeedKph: spec.speedKph,
            cue:
                'Mantenha ${_speedLabel(spec.speedKph)} km/h com passada leve e sem inclinação.',
          ),
          if (index < spec.speedRepeats - 1)
            WorkoutInterval(
              type: ActivityType.walk,
              durationSeconds: spec.speedRecoverySeconds,
              targetSpeedKph: 5.0,
              cue: 'Recuperação ativa em caminhada leve.',
            ),
        ],
      ).expand((items) => items),
      _cooldown(),
    ],
  );
}

WorkoutSession _tempoSession(_TafWeekSpec spec) {
  return WorkoutSession(
    title: 'Dia 2 - Tempo contínuo',
    modality: ActivityModality.treadmill,
    intervals: [
      _warmup(),
      WorkoutInterval(
        type: ActivityType.run,
        durationSeconds: spec.tempoSeconds,
        targetSpeedKph: spec.tempoKph,
        cue:
            'Corra em ritmo constante a ${_speedLabel(spec.tempoKph)} km/h, sem inclinação.',
      ),
      _cooldown(),
    ],
  );
}

WorkoutSession _testSession(_TafWeekSpec spec, {required bool isFinal}) {
  return WorkoutSession(
    title: isFinal
        ? 'Dia 3 - Teste TAF (3 km em 12 min)'
        : 'Dia 3 - Simulado 12 min',
    modality: ActivityModality.treadmill,
    intervals: [
      _warmup(),
      WorkoutInterval(
        type: ActivityType.run,
        durationSeconds: 12 * 60,
        targetSpeedKph: spec.testKph,
        cue: isFinal
            ? 'TESTE TAF: 3 km em 12 min. Mantenha 15,0 km/h do início ao fim, sem inclinação.'
            : 'Simulado de 12 min a ${_speedLabel(spec.testKph)} km/h. Sem inclinação.',
      ),
      _cooldown(),
    ],
  );
}

String _speedLabel(double speed) =>
    speed.toStringAsFixed(1).replaceAll('.', ',');

WorkoutInterval _warmup() => WorkoutInterval(
  type: ActivityType.walk,
  durationSeconds: 300,
  targetSpeedKph: 5.0,
  cue: 'Aquecimento progressivo em caminhada.',
);

WorkoutInterval _cooldown() => WorkoutInterval(
  type: ActivityType.walk,
  durationSeconds: 300,
  targetSpeedKph: 4.5,
  cue: 'Reduza o ritmo gradualmente até parar.',
);
