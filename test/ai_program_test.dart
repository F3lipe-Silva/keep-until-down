import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/repositories/gym_repository.dart';
import 'package:keepuntildown/services/ai_chat_client.dart';
import 'package:keepuntildown/services/ai_program_generator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'AiProgramGenerator gera fallback completo sem depender de rede',
    () async {
      final generator = AiProgramGenerator();
      final plan = await generator.generateProgram(
        goal: 'hipertrofia',
        level: 'Intermediário',
        equipment: ['Barra', 'Halteres'],
        weeks: 4,
        daysPerWeek: 3,
      );

      expect(plan, isNotNull);
      expect(plan!.weeks, hasLength(4));
      expect(plan.weeks.every((week) => week.workouts.length == 3), isTrue);
      expect(plan.weeks.first.workouts, isNotEmpty);
    },
  );

  test('fallback usa o catálogo real e respeita os equipamentos', () async {
    final generator = AiProgramGenerator(client: AiChatClient(bearerToken: ''));
    final plan = await generator.generateProgram(
      goal: 'hipertrofia',
      level: 'Intermediário',
      equipment: ['Polia'],
      weeks: 1,
      daysPerWeek: 3,
    );

    final catalogNames = GymRepository()
        .getAllExercises()
        .map((exercise) => exercise.name)
        .toSet();
    final intervals = plan!.weeks
        .expand((week) => week.workouts)
        .cast<GymWorkoutSession>()
        .expand((workout) => workout.gymIntervals)
        .toList();

    expect(intervals, isNotEmpty);
    expect(intervals.any((interval) => interval.equipment == 'Polia'), isTrue);
    expect(
      intervals.every(
        (interval) =>
            interval.equipment == 'Polia' ||
            interval.equipment == 'Peso Corporal' ||
            interval.equipment == 'Nenhum',
      ),
      isTrue,
    );
    expect(
      intervals.every((interval) => catalogNames.contains(interval.exercise)),
      isTrue,
    );
  });
}
