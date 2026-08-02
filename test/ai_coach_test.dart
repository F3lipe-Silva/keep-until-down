// ignore_for_file: avoid_print
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/gym_workout.dart';
import 'package:keepuntildown/services/ai_coach_service.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform with MockPlatformInterfaceMixin {
  @override
  Future<String?> getApplicationDocumentsPath() async => '/tmp';

  @override
  Future<String?> getApplicationSupportPath() async => '/tmp';

  @override
  Future<String?> getTemporaryPath() async => '/tmp';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // allow real network calls in this test
  PathProviderPlatform.instance = _FakePathProvider();

  test(
    'AiCoachService - conselho de progressão',
    () async {
      final coach = AiCoachService();
      final sets = [
        GymSet(reps: 10, weight: 20.0, isCompleted: true),
        GymSet(reps: 10, weight: 20.0, isCompleted: true),
        GymSet(reps: 8, weight: 20.0, isCompleted: true),
      ];
      final advice = await coach.getProgressionAdvice(
        exerciseName: 'Supino Reto',
        muscleGroup: 'Peito',
        equipment: 'Barra',
        difficulty: 'Intermediário',
        currentSets: sets,
        targetReps: '8-12',
      );
      print('PROGRESSION: $advice');
      expect(advice, isNotNull);
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test(
    'AiCoachService - substituição de exercício',
    () async {
      final coach = AiCoachService();
      final sub = await coach.getExerciseSubstitution(
        originalExercise: 'Supino Reto',
        muscleGroup: 'Peito',
        equipment: 'Halteres',
        difficulty: 'Iniciante',
      );
      print('SUBSTITUTION: $sub');
      expect(sub, isNotNull);
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test(
    'AiCoachService - conselho genérico',
    () async {
      final coach = AiCoachService();
      final advice = await coach.getRawAdvice(
        'Como organizar uma semana de força com 4 dias? Responda em 2 frases.',
      );
      print('RAW: $advice');
      expect(advice, isNotNull);
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
