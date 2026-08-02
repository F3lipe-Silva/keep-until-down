// ignore_for_file: avoid_print
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/services/ai_program_generator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null; // allow real network calls in this test

  test(
    'AiProgramGenerator - gera programa 4 semanas x 3 dias',
    () async {
      final generator = AiProgramGenerator();
      final plan = await generator.generateProgram(
        goal: 'hipertrofia',
        level: 'Intermediário',
        equipment: ['Barra', 'Halteres'],
        weeks: 4,
        daysPerWeek: 3,
      );
      print('PLAN: ${plan?.title} | semanas=${plan?.weeks.length}');
      expect(plan, isNotNull);
      expect(plan!.weeks.length, greaterThanOrEqualTo(1));
      expect(plan.weeks.first.workouts, isNotEmpty);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
