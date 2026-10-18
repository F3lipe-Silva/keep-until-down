import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/gym_workout.dart';
import 'package:keepuntildown/services/ai_coach_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'AiCoachService fornece progressão local sem depender de rede',
    () async {
      final coach = AiCoachService();
      final sets = [
        GymSet(reps: 12, weight: 20.0, isCompleted: true),
        GymSet(reps: 12, weight: 20.0, isCompleted: true),
        GymSet(reps: 12, weight: 20.0, isCompleted: true),
      ];
      final advice = await coach.getProgressionAdvice(
        exerciseName: 'Supino Reto',
        muscleGroup: 'Peito',
        equipment: 'Barra',
        difficulty: 'Intermediário',
        currentSets: sets,
        targetReps: '8-12',
      );

      expect(advice, isNotNull);
      expect(advice, contains('aumente a carga'));
    },
  );

  test(
    'AiCoachService encontra substituição local do mesmo grupo muscular',
    () async {
      final coach = AiCoachService();
      final sub = await coach.getExerciseSubstitution(
        originalExercise: 'Supino Reto',
        muscleGroup: 'Peito',
        equipment: 'Halteres',
        difficulty: 'Iniciante',
      );

      expect(sub, isNotNull);
      expect(sub, isNot('Supino Reto'));
    },
  );

  test(
    'AiCoachService não inventa conselho genérico sem IA configurada',
    () async {
      final coach = AiCoachService();
      final advice = await coach.getRawAdvice(
        'Como organizar uma semana de força?',
      );

      expect(advice, isNull);
    },
  );
}
