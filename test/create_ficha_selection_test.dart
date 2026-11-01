import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/gym_workout.dart';
import 'package:keepuntildown/repositories/gym_repository.dart';
import 'package:keepuntildown/screens/academia/active_gym_screen.dart';
import 'package:keepuntildown/screens/academia/create_ficha_screen.dart';
import 'package:keepuntildown/screens/academia/widgets/exercise_library_view.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<String?> getApplicationDocumentsPath() async =>
      Directory.systemTemp.path;

  @override
  Future<String?> getApplicationSupportPath() async =>
      Directory.systemTemp.path;

  @override
  Future<String?> getTemporaryPath() async => Directory.systemTemp.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('kud-ficha-test-');
    await LocalStorageService().initialize(directory: tempDir);
  });

  setUp(() async {
    await LocalStorageService().replaceActiveData({});
    await GymRepository().loadAll();
  });

  testWidgets(
    'ExerciseLibraryView in selectMode allows multi-selection with order badges',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ExerciseLibraryView(selectMode: true)),
        ),
      );
      await tester.pumpAndSettle();

      // Verify ExerciseLibraryView is displayed
      expect(find.byType(ExerciseLibraryView), findsOneWidget);

      // Look for cards in the list
      final cards = find.byType(Card);
      expect(cards, findsWidgets);

      // Tap first exercise
      await tester.tap(cards.at(0));
      await tester.pumpAndSettle();

      // Badge '1' and confirm button should appear
      expect(find.text('1'), findsWidgets);
      expect(find.text('CONFIRMAR (1) EXERCÍCIO'), findsOneWidget);

      // Tap second exercise
      await tester.tap(cards.at(1));
      await tester.pumpAndSettle();

      // Badges '1' and '2' and confirm 2 exercicios
      expect(find.text('1'), findsWidgets);
      expect(find.text('2'), findsWidgets);
      expect(find.text('CONFIRMAR (2) EXERCÍCIOS'), findsOneWidget);

      // Deselect first exercise
      await tester.tap(cards.at(0));
      await tester.pumpAndSettle();

      // Now only 1 exercise selected
      expect(find.text('CONFIRMAR (1) EXERCÍCIO'), findsOneWidget);
    },
  );

  testWidgets(
    'CreateFichaScreen renders empty state, suggestions, and handles inputs',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CreateFichaScreen()));
      await tester.pumpAndSettle();

      // Initially empty state
      expect(find.text('Nenhum exercício adicionado ainda'), findsOneWidget);
      expect(find.text('EXERCÍCIOS'), findsOneWidget);

      // Name suggestions exist
      expect(find.text('Treino A - Peito & Tríceps'), findsOneWidget);

      // Tap suggestion chip to fill name
      await tester.tap(find.text('Treino A - Peito & Tríceps'));
      await tester.pumpAndSettle();

      final nameField = find.byType(TextField).first;
      expect(
        (tester.widget(nameField) as TextField).controller?.text,
        equals('Treino A - Peito & Tríceps'),
      );
    },
  );

  testWidgets(
    'CreateFichaScreen newly added exercise starts with 0 reps and 0 weight and enlarged action buttons',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CreateFichaScreen()));
      await tester.pumpAndSettle();

      // Tap "ADICIONAR EXERCÍCIOS"
      final addExerciseBtn = find.text('ADICIONAR EXERCÍCIOS');
      expect(addExerciseBtn, findsOneWidget);
      await tester.tap(addExerciseBtn);
      await tester.pumpAndSettle();

      // Select the first exercise from the library
      final cards = find.byType(Card);
      expect(cards, findsWidgets);
      await tester.tap(cards.first);
      await tester.pumpAndSettle();

      // Confirm selection
      final confirmBtn = find.text('CONFIRMAR (1) EXERCÍCIO');
      expect(confirmBtn, findsOneWidget);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // The exercise is now added. It should have 3 sets.
      // Weights and reps should be '--' placeholder because they start empty (0.0 kg and 0 reps).
      expect(find.text('--'), findsWidgets);

      // The enlarged "ADICIONAR NOVA SÉRIE" button should be present
      final addSetBtn = find.text('ADICIONAR NOVA SÉRIE');
      expect(addSetBtn, findsOneWidget);

      // Scroll until visible and tap "ADICIONAR NOVA SÉRIE"
      await tester.ensureVisible(addSetBtn);
      await tester.pumpAndSettle();
      await tester.tap(addSetBtn);
      await tester.pumpAndSettle();

      // Now there should be 4 sets
      expect(find.text('4'), findsWidgets);

      // Set delete icon should be present
      expect(find.byIcon(Icons.delete_outline_rounded), findsWidgets);
    },
  );

  testWidgets(
    'ActiveGymScreen renders horizontal pill selector and handles cyclical navigation',
    (WidgetTester tester) async {
      final ex1 = GymExercise(
        id: 'ex-1',
        name: 'Supino Reto',
        muscleGroup: 'Peito',
        equipment: 'Barra',
      );
      final ex2 = GymExercise(
        id: 'ex-2',
        name: 'Supino Inclinado',
        muscleGroup: 'Peito',
        equipment: 'Halteres',
      );
      final ex3 = GymExercise(
        id: 'ex-3',
        name: 'Crucifixo',
        muscleGroup: 'Peito',
        equipment: 'Halteres',
      );

      final sheet = GymWorkoutSheet(
        id: 'sheet-test',
        name: 'Treino A',
        exercises: [
          GymWorkoutExercise(
            exercise: ex1,
            sets: [GymSet(reps: 10, weight: 60.0, isCompleted: false)],
          ),
          GymWorkoutExercise(
            exercise: ex2,
            sets: [GymSet(reps: 10, weight: 24.0, isCompleted: false)],
          ),
          GymWorkoutExercise(
            exercise: ex3,
            sets: [GymSet(reps: 12, weight: 14.0, isCompleted: false)],
          ),
        ],
        restBetweenSets: 60,
        restBetweenExercises: 90,
      );

      await tester.pumpWidget(MaterialApp(home: ActiveGymScreen(sheet: sheet)));
      await tester.pumpAndSettle();

      // Horizontal pill selector shows all 3 exercises
      expect(find.text('Supino Reto'), findsWidgets);
      expect(find.text('Supino Inclinado'), findsWidgets);
      expect(find.text('Crucifixo'), findsWidgets);

      // Tap on Crucifixo pill (#3) to jump directly (sem aviso)
      await tester.tap(find.text('Crucifixo').first);
      await tester.pumpAndSettle();

      // Now current exercise header is Crucifixo
      expect(find.text('CRUCIFIXO'), findsWidgets);
    },
  );

  testWidgets(
    'ActiveGymScreen add exercise picker supports search and confirm',
    (tester) async {
      final ex1 = GymExercise(
        id: 'ex-picker-1',
        name: 'Supino Reto',
        muscleGroup: 'Peito',
        equipment: 'Barra',
      );
      final sheet = GymWorkoutSheet(
        id: 'sheet-picker',
        name: 'Treino A',
        exercises: [
          GymWorkoutExercise(
            exercise: ex1,
            sets: [GymSet(reps: 10, weight: 60.0, isCompleted: false)],
          ),
        ],
        restBetweenSets: 60,
        restBetweenExercises: 90,
      );

      await tester.pumpWidget(MaterialApp(home: ActiveGymScreen(sheet: sheet)));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Adicionar exercício'));
      await tester.pumpAndSettle();

      expect(find.text('ADICIONAR EXERCÍCIO'), findsOneWidget);
      expect(find.text('Buscar exercício...'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'Rosca Direta');
      await tester.pumpAndSettle();
      expect(find.text('Rosca Direta'), findsWidgets);
      expect(find.text('Supino Inclinado'), findsNothing);

      await tester.tap(find.text('Rosca Direta').last);
      await tester.pumpAndSettle();
      expect(find.text('ADICIONAR (1) EXERCÍCIO'), findsOneWidget);

      await tester.tap(find.text('ADICIONAR (1) EXERCÍCIO'));
      await tester.pumpAndSettle();

      expect(find.text('ADICIONAR EXERCÍCIO'), findsNothing);
      expect(find.text('Rosca Direta'), findsWidgets);
    },
  );

  testWidgets(
    'ActiveGymScreen asks which structural changes to keep on finish',
    (tester) async {
      final ex1 = GymExercise(
        id: 'ex-keep-1',
        name: 'Supino Reto',
        muscleGroup: 'Peito',
        equipment: 'Barra',
      );
      final ex2 = GymExercise(
        id: 'ex-keep-2',
        name: 'Puxada Alta',
        muscleGroup: 'Costas',
        equipment: 'Polia',
      );
      final sheet = GymWorkoutSheet(
        id: 'sheet-keep-changes',
        name: 'Treino A',
        exercises: [
          GymWorkoutExercise(
            exercise: ex1,
            sets: [GymSet(reps: 10, weight: 60.0, isCompleted: false)],
          ),
          GymWorkoutExercise(
            exercise: ex2,
            sets: [GymSet(reps: 12, weight: 40.0, isCompleted: false)],
          ),
        ],
        restBetweenSets: 60,
        restBetweenExercises: 90,
      );

      await tester.pumpWidget(MaterialApp(home: ActiveGymScreen(sheet: sheet)));
      await tester.pumpAndSettle();

      // Remove o exercício atual
      await tester.tap(find.byTooltip('Mais opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remover exercício atual'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('REMOVER'));
      await tester.pumpAndSettle();

      final finishButton = find.text('FINALIZAR TREINO');
      await tester.ensureVisible(finishButton);
      await tester.pumpAndSettle();
      await tester.tap(finishButton);
      await tester.pumpAndSettle();

      // O pop-up lista as alterações e permite escolher o que manter
      expect(find.text('Manter alterações?'), findsOneWidget);
      expect(find.text('Exclusões'), findsOneWidget);
      expect(find.text('DESCARTAR TUDO'), findsOneWidget);
      expect(find.text('MANTER'), findsOneWidget);

      // A seleção pode ser desmarcada
      await tester.tap(find.text('Exclusões'));
      await tester.pumpAndSettle();
      final checkbox = tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'Exclusões'),
      );
      expect(checkbox.value, isFalse);
    },
  );

  testWidgets(
    'CreateFichaScreen allows typing custom rest interval via numeric dialog',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: CreateFichaScreen()));
      await tester.pumpAndSettle();

      // Find the edit icon for rest interval
      final editIconFinder = find.byIcon(Icons.edit_outlined).first;
      expect(editIconFinder, findsOneWidget);

      // Scroll into view if needed and tap on the rest edit button
      await tester.ensureVisible(editIconFinder);
      await tester.pumpAndSettle();
      await tester.tap(editIconFinder);
      await tester.pumpAndSettle();

      // Dialog appears with title in AlertDialog
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('DESCANSO ENTRE SÉRIES'),
        ),
        findsOneWidget,
      );

      // Enter 75 seconds into the dialog's TextField
      final dialogTextField = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogTextField, '75');
      await tester.tap(find.text('CONFIRMAR'));
      await tester.pumpAndSettle();

      // Now 75s is displayed
      expect(find.text('75s'), findsOneWidget);
    },
  );
}
