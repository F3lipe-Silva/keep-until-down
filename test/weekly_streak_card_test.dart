import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/activity_modality.dart';
import 'package:keepuntildown/models/workout.dart';
import 'package:keepuntildown/screens/dashboard/widgets/weekly_streak_card.dart';
import 'package:keepuntildown/theme/app_theme.dart';

Workout _workout(DateTime date) => Workout(
  title: 'Treino',
  date: date,
  totalSeconds: 1800,
  path: const [],
  modality: ActivityModality.gym,
);

void main() {
  // 2026-11-02 é uma segunda-feira.
  DateTime weekDay(int offset) => DateTime(2026, 11, 2 + offset);

  group('WeeklyStreak', () {
    test('sem treinos ainda não zera se o limite não foi passado', () {
      final streak = WeeklyStreak.fromWorkouts(
        const [],
        now: weekDay(2), // quarta
        weeklyTarget: 4,
      );

      expect(streak.current, 0);
      expect(streak.trainedCount, 0);
      expect(streak.allowedRest, 3);
      expect(streak.restDaysUsed, 2); // segunda e terça
      expect(streak.remainingRest, 1);
      expect(streak.weekLost, isFalse);
    });

    test('soma todos os treinos quando está dentro do limite', () {
      final streak = WeeklyStreak.fromWorkouts(
        [
          _workout(weekDay(0)),
          _workout(weekDay(1)),
          _workout(weekDay(2)),
          _workout(weekDay(3)),
          _workout(weekDay(4)),
        ],
        now: weekDay(5), // sábado
        restWeekdays: {DateTime.saturday, DateTime.sunday},
        weeklyTarget: 4,
      );

      expect(streak.current, 5);
      expect(streak.trainedCount, 5);
      expect(streak.targetMet, isTrue);
      expect(streak.weekLost, isFalse);
      expect(streak.restDaysUsed, 1); // sábado é descanso planejado
      expect(streak.remainingRest, 2);
    });

    test('descanso planejado dentro do limite não quebra a semana', () {
      final streak = WeeklyStreak.fromWorkouts(
        [
          _workout(weekDay(0)),
          _workout(weekDay(2)),
          _workout(weekDay(3)),
          _workout(weekDay(4)),
        ],
        now: weekDay(6), // domingo
        restWeekdays: {DateTime.tuesday, DateTime.saturday, DateTime.sunday},
        weeklyTarget: 4,
      );

      expect(streak.current, 4);
      expect(streak.restDaysUsed, 3);
      expect(streak.remainingRest, 0);
      expect(streak.weekLost, isFalse);
      expect(streak.targetMet, isTrue);
    });

    test('passar do limite zera a semana mesmo tendo treinado', () {
      final streak = WeeklyStreak.fromWorkouts(
        [_workout(weekDay(0)), _workout(weekDay(1)), _workout(weekDay(2))],
        now: weekDay(6), // domingo
        restWeekdays: {DateTime.saturday, DateTime.sunday},
        weeklyTarget: 4,
      );

      // Quinta, sexta, sábado e domingo sem treino = 4 descansos.
      expect(streak.restDaysUsed, 4);
      expect(streak.weekLost, isTrue);
      expect(streak.current, 0);
      expect(streak.trainedCount, 3);
      expect(streak.missedWeekdays, {DateTime.thursday, DateTime.friday});
      expect(streak.overBudgetWeekdays, contains(DateTime.sunday));
    });

    test('descanso planejado hoje conta na hora e pode zerar', () {
      final streak = WeeklyStreak.fromWorkouts(
        const [],
        now: weekDay(3), // quinta
        restWeekdays: {DateTime.thursday},
        weeklyTarget: 4,
      );

      // Segunda, terça, quarta e quinta sem treino = 4 descansos.
      expect(streak.restDaysUsed, 4);
      expect(streak.weekLost, isTrue);
      expect(streak.current, 0);
      expect(streak.plannedRestToday, isTrue);
    });

    test('dia de treino hoje ainda não conta como descanso', () {
      final streak = WeeklyStreak.fromWorkouts(
        const [],
        now: weekDay(3), // quinta
        restWeekdays: const {},
        weeklyTarget: 4,
      );

      // Segunda, terça e quarta passaram; quinta ainda pode ser treinada.
      expect(streak.restDaysUsed, 3);
      expect(streak.remainingRest, 0);
      expect(streak.weekLost, isFalse);
    });

    test('treinar em dia marcado como descanso conta como treino', () {
      final streak = WeeklyStreak.fromWorkouts(
        [_workout(weekDay(0)), _workout(weekDay(1)), _workout(weekDay(2))],
        now: weekDay(2), // quarta
        restWeekdays: {DateTime.wednesday},
        weeklyTarget: 4,
      );

      expect(streak.trainedWeekdays, {
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
      });
      expect(streak.restDaysUsed, 0);
      expect(streak.current, 3);
    });

    test('meta de 7 dias não permite nenhum descanso', () {
      final streak = WeeklyStreak.fromWorkouts(
        const [],
        now: weekDay(0), // segunda
        restWeekdays: {DateTime.monday},
        weeklyTarget: 7,
      );

      expect(streak.allowedRest, 0);
      expect(streak.restDaysUsed, 1);
      expect(streak.weekLost, isTrue);
    });

    test('meta de 1 dia permite até 6 descansos', () {
      final streak = WeeklyStreak.fromWorkouts(
        [_workout(weekDay(0))],
        now: weekDay(6), // domingo
        restWeekdays: {
          DateTime.tuesday,
          DateTime.wednesday,
          DateTime.thursday,
          DateTime.friday,
          DateTime.saturday,
          DateTime.sunday,
        },
        weeklyTarget: 1,
      );

      expect(streak.allowedRest, 6);
      expect(streak.restDaysUsed, 6);
      expect(streak.weekLost, isFalse);
      expect(streak.current, 1);
      expect(streak.targetMet, isTrue);
    });

    test('ignora treinos fora da semana e no futuro', () {
      final streak = WeeklyStreak.fromWorkouts(
        [
          _workout(DateTime(2026, 11, 1)), // domingo anterior
          _workout(weekDay(4)), // sexta futura
        ],
        now: weekDay(2),
        weeklyTarget: 4,
      );

      expect(streak.trainedWeekdays, isEmpty);
      expect(streak.current, 0);
    });
  });

  testWidgets('card mostra a meta e os dias treinados', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          backgroundColor: AppColors.background,
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: WeeklyStreakCard(
              today: weekDay(4), // sexta
              weeklyTarget: 4,
              restWeekdays: {DateTime.saturday, DateTime.sunday},
              workouts: [
                _workout(weekDay(0)),
                _workout(weekDay(1)),
                _workout(weekDay(2)),
                _workout(weekDay(3)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('4'), findsOneWidget);
    expect(find.text('DIAS TREINADOS'), findsOneWidget);
    expect(find.text('META 4'), findsOneWidget);
    expect(
      find.text('Meta batida! 4 dias treinados nesta semana.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
    expect(find.text('DESCANSO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('card zera a semana quando passa do limite', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          backgroundColor: AppColors.background,
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: WeeklyStreakCard(
              today: weekDay(6), // domingo
              weeklyTarget: 4,
              restWeekdays: {DateTime.saturday, DateTime.sunday},
              workouts: [
                _workout(weekDay(0)),
                _workout(weekDay(1)),
                _workout(weekDay(2)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0'), findsOneWidget);
    expect(find.textContaining('Semana zerada'), findsOneWidget);
    expect(find.text('META 4'), findsOneWidget);
    expect(find.text('FALTOU'), findsOneWidget);
    expect(find.text('LIMITE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('card avisa quando a rotina tem descansos demais', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          backgroundColor: AppColors.background,
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: WeeklyStreakCard(
              today: weekDay(0), // segunda
              weeklyTarget: 4,
              restWeekdays: {
                DateTime.tuesday,
                DateTime.wednesday,
                DateTime.thursday,
                DateTime.friday,
              },
              workouts: const [],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('ROTINA COM 4 DESCANSOS'), findsOneWidget);
    expect(find.textContaining('LIMITE 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('card usa singular para um dia treinado', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          backgroundColor: AppColors.background,
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: WeeklyStreakCard(
              today: weekDay(0), // segunda
              weeklyTarget: 4,
              workouts: [_workout(weekDay(0))],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    expect(find.text('DIA TREINADO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
