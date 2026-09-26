// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import '../models/gym_workout.dart';
import '../models/training_session.dart';
import '../services/appwrite_service.dart';

class GymRepository {
  static final GymRepository _instance = GymRepository._internal();
  factory GymRepository() => _instance;
  GymRepository._internal();

  final List<GymWorkoutSheet> _sheets = [];
  final List<GymExercise> _customExercises = [];
  final List<TrainingSession> _history = [];

  List<GymWorkoutSheet> get sheets => List.unmodifiable(_sheets);
  List<GymExercise> get customExercises => List.unmodifiable(_customExercises);
  List<TrainingSession> get history => List.unmodifiable(_history);

  final List<GymExercise> _defaultExercises = [
    // Peito - Academia
    GymExercise(
      id: 'def_sup_reto',
      name: 'Supino Reto',
      muscleGroup: 'Peito',
      description: 'Deitado no banco reto, segure a barra com pegada média-larga. Desça a barra de forma controlada até o peito e empurre-a de volta explosivamente estendendo os braços.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_sup_inc',
      name: 'Supino Inclinado',
      muscleGroup: 'Peito',
      description: 'Em um banco inclinado a 30-45 graus, empurre os halteres verticalmente a partir da linha do peitoral. Desça controlando o peso até alongar bem a musculatura do peitoral superior.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_crossover',
      name: 'Crossover',
      muscleGroup: 'Peito',
      description: 'Ajuste as polias na posição alta. Posicione o corpo ligeiramente à frente e puxe os cabos para baixo e para o centro, cruzando as mãos ao final para contrair o peitoral.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_pec_deck',
      name: 'Pec Deck (Voador)',
      muscleGroup: 'Peito',
      description: 'Sente-se na máquina com as costas apoiadas. Segure os apoios e junte os braços à frente mantendo os cotovelos levemente flexionados, focando no aperto do peitoral.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    // Costas - Academia
    GymExercise(
      id: 'def_puxada_alta',
      name: 'Puxada Alta',
      muscleGroup: 'Costas',
      description: 'Sentado na máquina com pegada aberta na barra, puxe-a para baixo em direção à parte superior do peito enquanto contrai as escápulas e projeta o peito para cima.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_remada_curv',
      name: 'Remada Curvada',
      muscleGroup: 'Costas',
      description: 'Fique em pé com os pés na largura dos ombros, incline o tronco para a frente mantendo as costas eretas. Puxe a barra em direção ao abdômen flexionando os cotovelos.',
      type: 'gym',
      difficulty: 'Avançado',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_remada_baixa',
      name: 'Remada Baixa',
      muscleGroup: 'Costas',
      description: 'Sentado, apoie os pés e segure o puxador triângulo. Puxe-o em direção à cintura mantendo a postura ereta e fechando as escápulas na contração máxima.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_barra_fixa',
      name: 'Barra Fixa',
      muscleGroup: 'Costas',
      description: 'Segure na barra suspensa com pegada pronada (palmas para a frente) e puxe todo o peso do corpo para cima até passar o queixo da barra. Retorne de forma lenta.',
      type: 'gym',
      difficulty: 'Avançado',
      equipment: 'Barra Fixa',
    ),
    // Pernas - Academia
    GymExercise(
      id: 'def_agachamento',
      name: 'Agachamento Livre',
      muscleGroup: 'Pernas',
      description: 'Com a barra apoiada no trapézio, flexione os joelhos e empurre os quadris para trás como se fosse sentar. Desça até as coxas ficarem paralelas ao chão e suba empurrando os calcanhares.',
      type: 'gym',
      difficulty: 'Avançado',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_leg_press',
      name: 'Leg Press 45',
      muscleGroup: 'Pernas',
      description: 'Sentado na máquina, apoie os pés na plataforma na largura dos ombros. Destrave a máquina e flexione os joelhos a 90 graus, em seguida empurre a plataforma estendendo as pernas.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_extensora',
      name: 'Cadeira Extensora',
      muscleGroup: 'Pernas',
      description: 'Ajuste a máquina para o seu tamanho, apoie as costas e coloque os pés sob o rolo. Estenda as pernas para cima contraindo totalmente os quadríceps.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_flexora',
      name: 'Mesa Flexora',
      muscleGroup: 'Pernas',
      description: 'Deitado de bruços, posicione o rolo acima do calcanhar. Flexione os joelhos puxando o peso em direção aos glúteos e controle a descida para trabalhar os posteriores da coxa.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_panturrilha',
      name: 'Panturrilha Sentado',
      muscleGroup: 'Pernas',
      description: 'Sentado na máquina com o apoio sobre as coxas, empurre a plataforma elevando os calcanhares na contração máxima e retorne descendo os calcanhares para alongar.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    // Ombros - Academia
    GymExercise(
      id: 'def_desenv_halt',
      name: 'Desenvolvimento Halteres',
      muscleGroup: 'Ombros',
      description: 'Sentado em um banco reto, eleve os halteres acima da cabeça até os braços ficarem estendidos. Desça controladamente até a linha das orelhas ou ombros.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_elev_lateral',
      name: 'Elevação Lateral',
      muscleGroup: 'Ombros',
      description: 'De pé com halteres nas mãos, eleve os braços lateralmente até que os cotovelos fiquem alinhados com a altura dos ombros. Desça devagar contendo o movimento.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_elev_frontal',
      name: 'Elevação Frontal',
      muscleGroup: 'Ombros',
      description: 'De pé com halteres à frente das coxas, eleve um halter de cada vez à sua frente até a altura do queixo, mantendo os braços quase esticados.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    // Bíceps - Academia
    GymExercise(
      id: 'def_rosca_direta',
      name: 'Rosca Direta',
      muscleGroup: 'Bíceps',
      description: 'Segurando a barra com pegada supinada na largura dos ombros, flexione os cotovelos aproximando a barra dos ombros sem mover a parte superior dos braços.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_rosca_alt',
      name: 'Rosca Alternada',
      muscleGroup: 'Bíceps',
      description: 'Sentado ou em pé, segure halteres com pegada neutra. Eleve um halter por vez rotacionando o punho para cima (supinação) no topo do movimento.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_rosca_mart',
      name: 'Rosca Martelo',
      muscleGroup: 'Bíceps',
      description: 'Segure os halteres com as palmas voltadas uma para a outra (pegada neutra). Flexione os cotovelos trazendo o halter para cima sem rotacionar o punho.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    // Tríceps - Academia
    GymExercise(
      id: 'def_triceps_pulley',
      name: 'Tríceps Pulley',
      muscleGroup: 'Tríceps',
      description: 'Com as mãos na barra conectada ao cabo alto, mantenha os cotovelos fixados ao lado do corpo e estenda os braços empurrando a barra para baixo.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_triceps_testa',
      name: 'Tríceps Testa',
      muscleGroup: 'Tríceps',
      description: 'Deitado no banco reto segurando uma barra W acima dos ombros, flexione apenas os cotovelos descendo a barra em direção à sua testa. Empurre de volta.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_triceps_corda',
      name: 'Tríceps Corda',
      muscleGroup: 'Tríceps',
      description: 'Na polia alta utilizando a corda, empurre as mãos para baixo abrindo as pontas da corda ao final do movimento para contrair a cabeça lateral do tríceps.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),
    // Abdômen - Academia
    GymExercise(
      id: 'def_abs_supra',
      name: 'Abdominal Supra',
      muscleGroup: 'Abdômen',
      description: 'Deitado de costas, flexione os joelhos e coloque as mãos atrás da cabeça. Tire os ombros do chão contraindo o abdômen e retorne devagar.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Nenhum',
    ),
    GymExercise(
      id: 'def_abs_infra',
      name: 'Abdominal Infra',
      muscleGroup: 'Abdômen',
      description: 'Deitado de costas com as mãos sob o quadril, eleve as pernas esticadas até 90 graus e desça devagar quase tocando o chão.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Nenhum',
    ),

    // ==========================================
    // SEÇÃO DE CALISTENIA (Peso Corporal / Bodyweight)
    // ==========================================
    GymExercise(
      id: 'def_pushup',
      name: 'Flexão de Braço',
      muscleGroup: 'Peito',
      description: 'Apoiado no chão com as mãos na largura dos ombros e corpo totalmente alinhado da cabeça aos calcanhares. Desça o peito até quase encostar no chão e empurre de volta.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_pullup',
      name: 'Barra Fixa Pronada',
      muscleGroup: 'Costas',
      description: 'Pendure-se na barra com as mãos em pegada pronada (palmas para a frente). Puxe o corpo verticalmente para cima até que o queixo passe a linha da barra.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Barra Fixa',
    ),
    GymExercise(
      id: 'def_chinup',
      name: 'Barra Fixa Supinada',
      muscleGroup: 'Bíceps',
      description: 'Pendure-se na barra com as palmas voltadas para você (pegada supinada). Puxe o corpo com foco nos bíceps e costas até passar o queixo.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Barra Fixa',
    ),
    GymExercise(
      id: 'def_dips',
      name: 'Paralelas',
      muscleGroup: 'Tríceps',
      description: 'Apoiado com as mãos nas barras paralelas suspendendo o corpo. Flexione os cotovelos descendo o corpo até que os braços formem um ângulo de 90 graus e empurre para cima.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Barras Paralelas',
    ),
    GymExercise(
      id: 'def_muscleup',
      name: 'Muscle-Up',
      muscleGroup: 'Costas',
      description: 'Pendurado na barra, faça uma puxada explosiva arqueando ligeiramente o corpo, realize a transição rápida dos punhos por cima da barra e empurre-se para cima.',
      type: 'calisthenics',
      difficulty: 'Avançado',
      equipment: 'Barra Fixa',
    ),
    GymExercise(
      id: 'def_pistol',
      name: 'Agachamento Pistol',
      muscleGroup: 'Pernas',
      description: 'De pé em uma única perna, estenda a outra perna à frente. Agache totalmente de forma controlada mantendo o equilíbrio e suba empurrando com a perna de apoio.',
      type: 'calisthenics',
      difficulty: 'Avançado',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_lsit',
      name: 'L-Sit',
      muscleGroup: 'Abdômen',
      description: 'Apoiado nas paralelas ou no chão, eleve as pernas esticadas paralelas ao chão de modo a manter o corpo em formato de L sustentado pela força do abdômen.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Barras Paralelas',
    ),
    GymExercise(
      id: 'def_plank',
      name: 'Prancha Abdominal',
      muscleGroup: 'Abdômen',
      description: 'Mantenha os antebraços e pontas dos pés no chão, contraindo o core intensamente e mantendo a coluna reta por tempo sustentado.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_dec_pushup',
      name: 'Flexão Declinada',
      muscleGroup: 'Peito',
      description: 'Realize flexões de braço convencionais, porém com os pés apoiados em um banco ou plataforma elevada, direcionando a carga para a parte superior do peitoral.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_handstand_pushup',
      name: 'Flexão de Ponta-Cabeça',
      muscleGroup: 'Ombros',
      description: 'Posicione-se de ponta-cabeça (parada de mão) contra a parede. Flexione os cotovelos até a cabeça quase tocar o chão e empurre vigorosamente para retornar.',
      type: 'calisthenics',
      difficulty: 'Avançado',
      equipment: 'Peso Corporal',
    ),
  ];

  List<GymExercise> getAllExercises() {
    return [..._defaultExercises, ..._customExercises];
  }

  static const String _sheetsCollection = 'gym_sheets';
  static const String _exercisesCollection = 'gym_custom_exercises';
  static const String _historyCollection = 'gym_history';

  Future<void> loadAll() async {
    await loadCustomExercises();
    await loadSheets();
    await loadHistory();
  }

  Future<void> loadSheets() async {
    try {
      final res = await AppwriteService.database.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: _sheetsCollection,
      );
      _sheets.clear();
      for (final doc in res.documents) {
        _sheets.add(GymWorkoutSheet.fromJson(_docDataToSheetJson(doc)));
      }
    } catch (_) {
      // Offline: keep current in-memory state.
    }
  }

  Future<void> loadCustomExercises() async {
    try {
      final res = await AppwriteService.database.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: _exercisesCollection,
      );
      _customExercises.clear();
      for (final doc in res.documents) {
        _customExercises.add(GymExercise.fromJson(_docDataToExerciseJson(doc)));
      }
    } catch (_) {
      // Offline: keep current in-memory state.
    }
  }

  Future<void> addSheet(GymWorkoutSheet sheet) async {
    _sheets.add(sheet);
    try {
      await AppwriteService.database.createDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _sheetsCollection,
        documentId: sheet.id,
        data: _sheetToData(sheet),
      );
    } catch (_) {}
  }

  Future<void> updateSheet(GymWorkoutSheet updatedSheet) async {
    final idx = _sheets.indexWhere((s) => s.id == updatedSheet.id);
    if (idx != -1) {
      _sheets[idx] = updatedSheet;
    }
    try {
      await AppwriteService.database.upsertDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _sheetsCollection,
        documentId: updatedSheet.id,
        data: _sheetToData(updatedSheet),
      );
    } catch (_) {}
  }

  Future<void> deleteSheet(String id) async {
    _sheets.removeWhere((s) => s.id == id);
    try {
      await AppwriteService.database.deleteDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _sheetsCollection,
        documentId: id,
      );
    } catch (_) {}
  }

  Future<void> addCustomExercise(GymExercise exercise) async {
    _customExercises.add(exercise);
    try {
      await AppwriteService.database.createDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _exercisesCollection,
        documentId: exercise.id,
        data: _exerciseToData(exercise),
      );
    } catch (_) {}
  }

  Future<void> updateCustomExercise(GymExercise exercise) async {
    final idx = _customExercises.indexWhere((e) => e.id == exercise.id);
    if (idx != -1) {
      _customExercises[idx] = exercise;
    }
    try {
      await AppwriteService.database.upsertDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _exercisesCollection,
        documentId: exercise.id,
        data: _exerciseToData(exercise),
      );
    } catch (_) {}
  }

  Future<void> deleteCustomExercise(String id) async {
    _customExercises.removeWhere((e) => e.id == id);
    try {
      await AppwriteService.database.deleteDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _exercisesCollection,
        documentId: id,
      );
    } catch (_) {}
  }

  // ==========================================
  // TREINOS CONCLUÍDOS - HISTÓRICO
  // ==========================================
  Future<void> loadHistory() async {
    try {
      final res = await AppwriteService.database.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: _historyCollection,
        queries: [Query.orderDesc('completedAt')],
      );
      _history.clear();
      for (final doc in res.documents) {
        _history.add(TrainingSession.fromJson(_docDataToSessionJson(doc)));
      }
    } catch (_) {
      // Offline: keep current in-memory state.
    }
  }

  Future<void> saveToHistory(TrainingSession session) async {
    _history.add(session);
    try {
      await AppwriteService.database.createDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: _historyCollection,
        documentId: ID.unique(),
        data: _sessionToData(session),
      );
    } catch (_) {}
  }

  /// Returns all completed sessions that included the given exercise name.
  List<TrainingSession> getHistoryForExercise(String exerciseName) {
    return _history.where((sess) {
      return sess.exercises.any((e) => e.exerciseName == exerciseName);
    }).toList();
  }

  // ==========================================
  // PROGRAMAÇÃO DE TREINOS PRÉ-DEFINIDOS (Presets)
  // ==========================================
  List<GymWorkoutSheet> getPresetSheets() {
    return [
      GymWorkoutSheet(
        id: 'pre_abc_a',
        name: 'Treino A - Peito & Tríceps (Hipertrofia)',
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_sup_reto'),
            sets: [GymSet(reps: 10, weight: 20.0), GymSet(reps: 10, weight: 20.0), GymSet(reps: 8, weight: 25.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_sup_inc'),
            sets: [GymSet(reps: 10, weight: 14.0), GymSet(reps: 10, weight: 14.0), GymSet(reps: 8, weight: 16.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_crossover'),
            sets: [GymSet(reps: 12, weight: 15.0), GymSet(reps: 10, weight: 20.0), GymSet(reps: 10, weight: 20.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_triceps_pulley'),
            sets: [GymSet(reps: 12, weight: 30.0), GymSet(reps: 12, weight: 30.0), GymSet(reps: 10, weight: 35.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_triceps_testa'),
            sets: [GymSet(reps: 10, weight: 8.0), GymSet(reps: 10, weight: 8.0), GymSet(reps: 8, weight: 10.0)],
          ),
        ],
      ),
      GymWorkoutSheet(
        id: 'pre_abc_b',
        name: 'Treino B - Costas & Bíceps (Hipertrofia)',
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_puxada_alta'),
            sets: [GymSet(reps: 12, weight: 40.0), GymSet(reps: 10, weight: 45.0), GymSet(reps: 10, weight: 45.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_remada_curv'),
            sets: [GymSet(reps: 10, weight: 15.0), GymSet(reps: 10, weight: 15.0), GymSet(reps: 8, weight: 20.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_rosca_direta'),
            sets: [GymSet(reps: 12, weight: 10.0), GymSet(reps: 10, weight: 12.0), GymSet(reps: 10, weight: 12.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_rosca_alt'),
            sets: [GymSet(reps: 10, weight: 10.0), GymSet(reps: 10, weight: 10.0), GymSet(reps: 10, weight: 10.0)],
          ),
        ],
      ),
      GymWorkoutSheet(
        id: 'pre_abc_c',
        name: 'Treino C - Pernas & Ombros (Completo)',
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_agachamento'),
            sets: [GymSet(reps: 10, weight: 20.0), GymSet(reps: 10, weight: 20.0), GymSet(reps: 8, weight: 30.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_leg_press'),
            sets: [GymSet(reps: 12, weight: 80.0), GymSet(reps: 10, weight: 100.0), GymSet(reps: 10, weight: 100.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_desenv_halt'),
            sets: [GymSet(reps: 10, weight: 12.0), GymSet(reps: 10, weight: 12.0), GymSet(reps: 8, weight: 14.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_elev_lateral'),
            sets: [GymSet(reps: 12, weight: 8.0), GymSet(reps: 12, weight: 8.0), GymSet(reps: 10, weight: 10.0)],
          ),
        ],
      ),
      GymWorkoutSheet(
        id: 'pre_calist_init',
        name: 'Calistenia Iniciante - Corpo Inteiro',
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_pushup'),
            sets: [GymSet(reps: 10, weight: 0.0), GymSet(reps: 10, weight: 0.0), GymSet(reps: 8, weight: 0.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_chinup'),
            sets: [GymSet(reps: 6, weight: 0.0), GymSet(reps: 5, weight: 0.0), GymSet(reps: 4, weight: 0.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_agachamento'), // squat
            sets: [GymSet(reps: 15, weight: 0.0), GymSet(reps: 15, weight: 0.0), GymSet(reps: 15, weight: 0.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_plank'),
            sets: [GymSet(reps: 45, weight: 0.0), GymSet(reps: 40, weight: 0.0), GymSet(reps: 30, weight: 0.0)],
          ),
        ],
      ),
      GymWorkoutSheet(
        id: 'pre_calist_adv',
        name: 'Calistenia Avançada - Força & Habilidade',
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_muscleup'),
            sets: [GymSet(reps: 5, weight: 0.0), GymSet(reps: 4, weight: 0.0), GymSet(reps: 3, weight: 0.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_dips'),
            sets: [GymSet(reps: 12, weight: 0.0), GymSet(reps: 12, weight: 0.0), GymSet(reps: 10, weight: 0.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_pullup'),
            sets: [GymSet(reps: 10, weight: 0.0), GymSet(reps: 10, weight: 0.0), GymSet(reps: 8, weight: 0.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_pistol'),
            sets: [GymSet(reps: 8, weight: 0.0), GymSet(reps: 8, weight: 0.0), GymSet(reps: 6, weight: 0.0)],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_lsit'),
            sets: [GymSet(reps: 20, weight: 0.0), GymSet(reps: 15, weight: 0.0), GymSet(reps: 15, weight: 0.0)],
          ),
        ],
      ),
    ];
  }

  Future<void> importPresetSheet(GymWorkoutSheet preset) async {
    final exists = _sheets.any((s) => s.name.toLowerCase() == preset.name.toLowerCase());
    if (!exists) {
      final imported = GymWorkoutSheet(
        id: 'sh_imp_${DateTime.now().millisecondsSinceEpoch}_${preset.id}',
        name: preset.name,
        exercises: preset.exercises.map((ex) {
          return GymWorkoutExercise(
            exercise: ex.exercise,
            sets: ex.sets.map((s) => GymSet(reps: s.reps, weight: s.weight)).toList(),
          );
        }).toList(),
      );
      _sheets.add(imported);
      try {
        await AppwriteService.database.createDocument(
          databaseId: AppwriteService.databaseId,
          collectionId: _sheetsCollection,
          documentId: imported.id,
          data: _sheetToData(imported),
        );
      } catch (_) {}
    }
  }

  // ==========================================
  // Serialização para o Appwrite (JSON strings)
  // ==========================================
  Map<String, dynamic> _sheetToData(GymWorkoutSheet sheet) => {
        'name': sheet.name,
        'exercises': jsonEncode(sheet.exercises.map((e) => e.toJson()).toList()),
        'lastCompleted': sheet.lastCompleted?.toIso8601String(),
        'restBetweenSets': sheet.restBetweenSets,
        'restBetweenExercises': sheet.restBetweenExercises,
      };

  Map<String, dynamic> _exerciseToData(GymExercise e) => {
        'name': e.name,
        'muscleGroup': e.muscleGroup,
        'isCustom': e.isCustom,
        'description': e.description,
        'type': e.type,
        'difficulty': e.difficulty,
        'equipment': e.equipment,
      };

  Map<String, dynamic> _sessionToData(TrainingSession s) => {
        'sheetId': s.sheetId,
        'sheetName': s.sheetName,
        'completedAt': s.completedAt.toIso8601String(),
        'durationSeconds': s.durationSeconds,
        'exercises': jsonEncode(s.exercises.map((e) => e.toJson()).toList()),
      };

  Map<String, dynamic> _docDataToSheetJson(Document doc) {
    final d = doc.data;
    return {
      'id': doc.$id,
      'name': d['name'],
      'exercises': jsonDecode(d['exercises']),
      'lastCompleted': d['lastCompleted'],
      'restBetweenSets': d['restBetweenSets'] ?? 60,
      'restBetweenExercises': d['restBetweenExercises'] ?? 120,
    };
  }

  Map<String, dynamic> _docDataToExerciseJson(Document doc) {
    final d = doc.data;
    return {
      'id': doc.$id,
      'name': d['name'],
      'muscleGroup': d['muscleGroup'],
      'isCustom': d['isCustom'] ?? false,
      'description': d['description'],
      'type': d['type'] ?? 'gym',
      'difficulty': d['difficulty'] ?? 'Geral',
      'equipment': d['equipment'] ?? 'Nenhum',
    };
  }

  Map<String, dynamic> _docDataToSessionJson(Document doc) {
    final d = doc.data;
    return {
      'sheetId': d['sheetId'],
      'sheetName': d['sheetName'],
      'completedAt': d['completedAt'],
      'durationSeconds': d['durationSeconds'],
      'exercises': jsonDecode(d['exercises']),
    };
  }
}
