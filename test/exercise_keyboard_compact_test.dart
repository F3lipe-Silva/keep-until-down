import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/models/gym_workout.dart';
import 'package:keepuntildown/repositories/gym_repository.dart';
import 'package:keepuntildown/screens/academia/active_gym_screen.dart';
import 'package:keepuntildown/screens/academia/widgets/exercise_library_view.dart';
import 'package:keepuntildown/screens/academia/widgets/exercise_picker_sheet.dart';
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

Widget _app(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void _setScreenSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void _openKeyboard(WidgetTester tester, {double height = 320}) {
  tester.view.viewInsets = FakeViewPadding(bottom: height);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('kud-kb-test-');
    await LocalStorageService().initialize(directory: dir);
    await GymRepository().loadAll();
  });

  testWidgets('library keeps filters compact with keyboard open', (
    tester,
  ) async {
    _setScreenSize(tester);
    await tester.pumpWidget(_app(const ExerciseLibraryView(selectMode: true)));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // Focar a busca é o que abre o teclado no app real.
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    // Filtros recolhidos em uma única linha
    expect(find.text('FILTROS'), findsOneWidget);
    expect(find.text('Calistenia'), findsNothing);
    // Lista continua visível
    expect(find.byType(Card), findsWidgets);

    await tester.tap(find.text('FILTROS'));
    await tester.pumpAndSettle();
    expect(find.text('Calistenia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('picker sheet is usable with keyboard open', (tester) async {
    _setScreenSize(tester);
    _openKeyboard(tester);
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (ctx) => Center(
            child: ElevatedButton(
              onPressed: () => showExercisePickerSheet(
                context: ctx,
                title: 'ADICIONAR EXERCÍCIO',
                exercises: GymRepository().getAllExercises(),
                multiSelect: true,
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.byType(ExercisePickerSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.text('FILTROS'), findsOneWidget);
    expect(find.text('Peito'), findsNothing);
    expect(find.byType(Card), findsWidgets);
    // Cabeçalho some com o teclado aberto; o fechar vai para a linha da busca.
    expect(find.text('ADICIONAR EXERCÍCIO'), findsNothing);
    expect(find.byTooltip('Fechar'), findsOneWidget);

    final sheetHeight = tester.getSize(find.byType(ExercisePickerSheet)).height;
    // O sheet deve ocupar praticamente toda a área acima do teclado.
    expect(sheetHeight, greaterThan(450));
  });

  testWidgets('rest overlay covers the whole screen without app bar', (
    tester,
  ) async {
    final sheet = GymWorkoutSheet(
      id: 'sheet-rest',
      name: 'Treino A',
      exercises: [
        GymWorkoutExercise(
          exercise: GymExercise(
            id: 'ex-rest-1',
            name: 'Supino Reto',
            muscleGroup: 'Peito',
            equipment: 'Barra',
          ),
          sets: [
            GymSet(reps: 10, weight: 40.0, isCompleted: false),
            GymSet(reps: 10, weight: 40.0, isCompleted: false),
          ],
        ),
      ],
      restBetweenSets: 60,
      restBetweenExercises: 90,
    );

    _setScreenSize(tester);
    await tester.pumpWidget(MaterialApp(home: ActiveGymScreen(sheet: sheet)));
    await tester.pumpAndSettle();

    // Conclui a primeira série para iniciar o descanso.
    await tester.tap(find.byIcon(Icons.check).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('DESCANSO ENTRE SÉRIES'), findsOneWidget);

    // O AppBar some e o overlay ocupa a tela inteira.
    expect(find.byType(AppBar), findsNothing);

    final overlay = find.byKey(const ValueKey('restTimerOverlay'));
    expect(overlay, findsOneWidget);
    expect(tester.getSize(overlay), const Size(400, 800));
    expect(tester.getTopLeft(overlay), Offset.zero);

    final skipButton = find.text('PULAR DESCANSO');
    expect(skipButton, findsOneWidget);
    expect(tester.getBottomRight(skipButton).dy, lessThanOrEqualTo(800));
    expect(tester.takeException(), isNull);

    // Encerra o descanso para não deixar timers pendentes.
    await tester.tap(skipButton);
    await tester.pump();
  });

  testWidgets('active gym hides chrome while the numeric keyboard is open', (
    tester,
  ) async {
    final sheet = GymWorkoutSheet(
      id: 'sheet-keyboard',
      name: 'Treino A',
      exercises: [
        GymWorkoutExercise(
          exercise: GymExercise(
            id: 'ex-kb-1',
            name: 'Supino Reto',
            muscleGroup: 'Peito',
            equipment: 'Barra',
          ),
          sets: [GymSet(reps: 10, weight: 40.0, isCompleted: false)],
        ),
        GymWorkoutExercise(
          exercise: GymExercise(
            id: 'ex-kb-2',
            name: 'Crucifixo',
            muscleGroup: 'Peito',
            equipment: 'Halteres',
          ),
          sets: [GymSet(reps: 12, weight: 14.0, isCompleted: false)],
        ),
      ],
      restBetweenSets: 60,
      restBetweenExercises: 90,
    );

    _setScreenSize(tester);
    await tester.pumpWidget(MaterialApp(home: ActiveGymScreen(sheet: sheet)));
    await tester.pumpAndSettle();

    // Sem teclado: cabeçalho de tempo, seletor de exercícios e painel inferior.
    expect(find.text('TEMPO'), findsOneWidget);
    expect(find.text('Crucifixo'), findsWidgets);
    expect(find.text('FINALIZAR TREINO'), findsOneWidget);

    // Foco e conexão de entrada precisam sobreviver à mudança de layout.
    final weightField = find.byType(TextFormField).first;
    await tester.showKeyboard(weightField);
    await tester.enterText(weightField, '12.5');
    final editorState = tester.state<EditableTextState>(
      find.byType(EditableText).first,
    );
    _openKeyboard(tester);
    await tester.pumpAndSettle();

    expect(tester.state(find.byType(EditableText).first), same(editorState));
    expect(editorState.widget.focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(editorState.widget.focusNode.hasFocus, isTrue);
    await tester.enterText(find.byType(TextFormField).first, '12.75');
    expect(editorState.widget.controller.text, '12.75');

    // Chrome recolhido: sobra espaço para as séries.
    expect(find.text('TEMPO'), findsNothing);
    expect(find.text('FINALIZAR TREINO'), findsNothing);
    // O exercício atual e os campos continuam visíveis.
    expect(find.text('SUPINO RETO'), findsOneWidget);
    expect(find.byType(TextFormField), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
