import '../models/gym_workout.dart';
import '../models/training_session.dart';
import '../services/local_storage_service.dart';

class GymRepository {
  static final GymRepository _instance = GymRepository._internal();
  factory GymRepository() => _instance;
  GymRepository._internal();

  static const int _exerciseCatalogVersion = 2;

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
      description:
          'Deitado no banco reto, segure a barra com pegada média-larga. Desça a barra de forma controlada até o peito e empurre-a de volta explosivamente estendendo os braços.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_sup_inc',
      name: 'Supino Inclinado',
      muscleGroup: 'Peito',
      description:
          'Em um banco inclinado a 30-45 graus, empurre os halteres verticalmente a partir da linha do peitoral. Desça controlando o peso até alongar bem a musculatura do peitoral superior.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_crossover',
      name: 'Crossover',
      muscleGroup: 'Peito',
      description:
          'Ajuste as polias na posição alta. Posicione o corpo ligeiramente à frente e puxe os cabos para baixo e para o centro, cruzando as mãos ao final para contrair o peitoral.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_pec_deck',
      name: 'Pec Deck (Voador)',
      muscleGroup: 'Peito',
      description:
          'Sente-se na máquina com as costas apoiadas. Segure os apoios e junte os braços à frente mantendo os cotovelos levemente flexionados, focando no aperto do peitoral.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    // Costas - Academia
    GymExercise(
      id: 'def_puxada_alta',
      name: 'Puxada Alta',
      muscleGroup: 'Costas',
      description:
          'Sentado na máquina com pegada aberta na barra, puxe-a para baixo em direção à parte superior do peito enquanto contrai as escápulas e projeta o peito para cima.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_remada_curv',
      name: 'Remada Curvada',
      muscleGroup: 'Costas',
      description:
          'Fique em pé com os pés na largura dos ombros, incline o tronco para a frente mantendo as costas eretas. Puxe a barra em direção ao abdômen flexionando os cotovelos.',
      type: 'gym',
      difficulty: 'Avançado',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_remada_baixa',
      name: 'Remada Baixa',
      muscleGroup: 'Costas',
      description:
          'Sentado, apoie os pés e segure o puxador triângulo. Puxe-o em direção à cintura mantendo a postura ereta e fechando as escápulas na contração máxima.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_barra_fixa',
      name: 'Barra Fixa',
      muscleGroup: 'Costas',
      description:
          'Segure na barra suspensa com pegada pronada (palmas para a frente) e puxe todo o peso do corpo para cima até passar o queixo da barra. Retorne de forma lenta.',
      type: 'gym',
      difficulty: 'Avançado',
      equipment: 'Barra Fixa',
    ),
    // Pernas - Academia
    GymExercise(
      id: 'def_agachamento',
      name: 'Agachamento Livre',
      muscleGroup: 'Pernas',
      description:
          'Com a barra apoiada no trapézio, flexione os joelhos e empurre os quadris para trás como se fosse sentar. Desça até as coxas ficarem paralelas ao chão e suba empurrando os calcanhares.',
      type: 'gym',
      difficulty: 'Avançado',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_leg_press',
      name: 'Leg Press 45',
      muscleGroup: 'Pernas',
      description:
          'Sentado na máquina, apoie os pés na plataforma na largura dos ombros. Destrave a máquina e flexione os joelhos a 90 graus, em seguida empurre a plataforma estendendo as pernas.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_extensora',
      name: 'Cadeira Extensora',
      muscleGroup: 'Pernas',
      description:
          'Ajuste a máquina para o seu tamanho, apoie as costas e coloque os pés sob o rolo. Estenda as pernas para cima contraindo totalmente os quadríceps.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_flexora',
      name: 'Mesa Flexora',
      muscleGroup: 'Pernas',
      description:
          'Deitado de bruços, posicione o rolo acima do calcanhar. Flexione os joelhos puxando o peso em direção aos glúteos e controle a descida para trabalhar os posteriores da coxa.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_panturrilha',
      name: 'Panturrilha Sentado',
      muscleGroup: 'Pernas',
      description:
          'Sentado na máquina com o apoio sobre as coxas, empurre a plataforma elevando os calcanhares na contração máxima e retorne descendo os calcanhares para alongar.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    // Ombros - Academia
    GymExercise(
      id: 'def_desenv_halt',
      name: 'Desenvolvimento Halteres',
      muscleGroup: 'Ombros',
      description:
          'Sentado em um banco reto, eleve os halteres acima da cabeça até os braços ficarem estendidos. Desça controladamente até a linha das orelhas ou ombros.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_elev_lateral',
      name: 'Elevação Lateral',
      muscleGroup: 'Ombros',
      description:
          'De pé com halteres nas mãos, eleve os braços lateralmente até que os cotovelos fiquem alinhados com a altura dos ombros. Desça devagar contendo o movimento.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_elev_frontal',
      name: 'Elevação Frontal',
      muscleGroup: 'Ombros',
      description:
          'De pé com halteres à frente das coxas, eleve um halter de cada vez à sua frente até a altura do queixo, mantendo os braços quase esticados.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    // Bíceps - Academia
    GymExercise(
      id: 'def_rosca_direta',
      name: 'Rosca Direta',
      muscleGroup: 'Bíceps',
      description:
          'Segurando a barra com pegada supinada na largura dos ombros, flexione os cotovelos aproximando a barra dos ombros sem mover a parte superior dos braços.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_rosca_alt',
      name: 'Rosca Alternada',
      muscleGroup: 'Bíceps',
      description:
          'Sentado ou em pé, segure halteres com pegada neutra. Eleve um halter por vez rotacionando o punho para cima (supinação) no topo do movimento.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_rosca_mart',
      name: 'Rosca Martelo',
      muscleGroup: 'Bíceps',
      description:
          'Segure os halteres com as palmas voltadas uma para a outra (pegada neutra). Flexione os cotovelos trazendo o halter para cima sem rotacionar o punho.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    // Tríceps - Academia
    GymExercise(
      id: 'def_triceps_pulley',
      name: 'Tríceps Pulley',
      muscleGroup: 'Tríceps',
      description:
          'Com as mãos na barra conectada ao cabo alto, mantenha os cotovelos fixados ao lado do corpo e estenda os braços empurrando a barra para baixo.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_triceps_testa',
      name: 'Tríceps Testa',
      muscleGroup: 'Tríceps',
      description:
          'Deitado no banco reto segurando uma barra W acima dos ombros, flexione apenas os cotovelos descendo a barra em direção à sua testa. Empurre de volta.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_triceps_corda',
      name: 'Tríceps Corda',
      muscleGroup: 'Tríceps',
      description:
          'Na polia alta utilizando a corda, empurre as mãos para baixo abrindo as pontas da corda ao final do movimento para contrair a cabeça lateral do tríceps.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),
    // Abdômen - Academia
    GymExercise(
      id: 'def_abs_supra',
      name: 'Abdominal Supra',
      muscleGroup: 'Abdômen',
      description:
          'Deitado de costas, flexione os joelhos e coloque as mãos atrás da cabeça. Tire os ombros do chão contraindo o abdômen e retorne devagar.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Nenhum',
    ),
    GymExercise(
      id: 'def_abs_infra',
      name: 'Abdominal Infra',
      muscleGroup: 'Abdômen',
      description:
          'Deitado de costas com as mãos sob o quadril, eleve as pernas esticadas até 90 graus e desça devagar quase tocando o chão.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Nenhum',
    ),

    // Peito - variações adicionais
    GymExercise(
      id: 'def_sup_declinado',
      name: 'Supino Declinado',
      muscleGroup: 'Peito',
      description:
          'No banco declinado, desça a barra de forma controlada até a região inferior do peitoral e empurre de volta mantendo as escápulas apoiadas.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_sup_maquina',
      name: 'Supino Máquina',
      muscleGroup: 'Peito',
      description:
          'Ajuste o banco para alinhar as manoplas ao meio do peito. Empurre à frente sem travar os cotovelos e retorne até sentir o peitoral alongar.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_crucifixo_halt',
      name: 'Crucifixo com Halteres',
      muscleGroup: 'Peito',
      description:
          'Deitado no banco, mantenha os cotovelos levemente flexionados e abra os braços até alongar o peitoral. Feche o arco aproximando os halteres sobre o peito.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_crossover_baixo',
      name: 'Crossover Baixo para Cima',
      muscleGroup: 'Peito',
      description:
          'Com as polias na posição baixa, conduza os cabos para cima e para o centro do corpo, terminando próximo à linha do peito com controle.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Polia',
    ),

    // Costas - variações adicionais
    GymExercise(
      id: 'def_remada_unilateral',
      name: 'Remada Unilateral com Halter',
      muscleGroup: 'Costas',
      description:
          'Apoie uma mão e um joelho no banco, mantenha a coluna neutra e puxe o halter em direção ao quadril, aproximando a escápula da coluna.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_remada_cavalinho',
      name: 'Remada Cavalinho',
      muscleGroup: 'Costas',
      description:
          'Com o tronco inclinado e a coluna neutra, puxe a barra em direção ao abdômen mantendo os cotovelos próximos ao corpo e controlando a descida.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_puxada_neutra',
      name: 'Puxada Pegada Neutra',
      muscleGroup: 'Costas',
      description:
          'Na polia alta, use pegada neutra e puxe o acessório em direção à parte superior do peito, mantendo o tronco estável e as escápulas deprimidas.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_pullover_polia',
      name: 'Pullover na Polia',
      muscleGroup: 'Costas',
      description:
          'Em pé diante da polia alta, mantenha os braços quase estendidos e leve a barra ou corda até as coxas usando a extensão dos ombros.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Polia',
    ),

    // Pernas e glúteos - variações adicionais
    GymExercise(
      id: 'def_stiff',
      name: 'Stiff',
      muscleGroup: 'Pernas',
      description:
          'Com a barra próxima às pernas, empurre o quadril para trás mantendo leve flexão dos joelhos e a coluna neutra. Suba contraindo posteriores e glúteos.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_terra_romeno',
      name: 'Levantamento Terra Romeno',
      muscleGroup: 'Pernas',
      description:
          'Parta em pé com a barra, faça uma dobradiça de quadril levando o peso para trás e desça até manter a lombar neutra e sentir os posteriores alongarem.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_afundo_halt',
      name: 'Afundo com Halteres',
      muscleGroup: 'Pernas',
      description:
          'Dê um passo à frente segurando halteres, flexione os dois joelhos até a perna traseira se aproximar do chão e retorne empurrando o pé da frente.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_bulgaro',
      name: 'Agachamento Búlgaro',
      muscleGroup: 'Pernas',
      description:
          'Apoie o pé traseiro em um banco e agache sobre a perna da frente mantendo o joelho alinhado com o pé. Suba pressionando o chão.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_hack_squat',
      name: 'Hack Squat',
      muscleGroup: 'Pernas',
      description:
          'Apoie costas e ombros na máquina, posicione os pés na plataforma e flexione os joelhos com controle antes de empurrar a plataforma para subir.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_hip_thrust',
      name: 'Hip Thrust',
      muscleGroup: 'Pernas',
      description:
          'Apoie a parte alta das costas no banco, mantenha a barra sobre o quadril e eleve a pelve até alinhar joelhos, quadris e ombros, contraindo os glúteos.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_adutora',
      name: 'Cadeira Adutora',
      muscleGroup: 'Pernas',
      description:
          'Sentado na máquina com as pernas abertas, aproxime as almofadas contra a resistência até contrair a parte interna das coxas e retorne devagar.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_abdutora',
      name: 'Cadeira Abdutora',
      muscleGroup: 'Pernas',
      description:
          'Sentado na máquina, abra os joelhos contra a resistência até contrair a lateral dos glúteos e retorne de forma controlada.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),
    GymExercise(
      id: 'def_panturrilha_em_pe',
      name: 'Panturrilha em Pé',
      muscleGroup: 'Pernas',
      description:
          'Com a ponta dos pés apoiada e os joelhos estendidos, eleve os calcanhares o máximo possível e desça de forma controlada até alongar a panturrilha.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Máquina',
    ),

    // Ombros - variações adicionais
    GymExercise(
      id: 'def_desenv_militar',
      name: 'Desenvolvimento Militar',
      muscleGroup: 'Ombros',
      description:
          'Em pé ou sentado, empurre a barra acima da cabeça mantendo o abdômen firme e a trajetória próxima ao rosto. Retorne até a altura dos ombros.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_arnold',
      name: 'Desenvolvimento Arnold',
      muscleGroup: 'Ombros',
      description:
          'Inicie com os halteres à frente do rosto e as palmas voltadas para você. Gire os braços enquanto empurra os halteres acima da cabeça.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_crucifixo_inverso',
      name: 'Crucifixo Inverso',
      muscleGroup: 'Ombros',
      description:
          'Incline o tronco mantendo a coluna neutra e abra os braços lateralmente com leve flexão dos cotovelos, focando no deltoide posterior.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_face_pull',
      name: 'Face Pull',
      muscleGroup: 'Ombros',
      description:
          'Na polia alta com corda, puxe em direção ao rosto abrindo as mãos para os lados e mantendo os cotovelos altos, aproximando as escápulas.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),

    // Bíceps - variações adicionais
    GymExercise(
      id: 'def_rosca_scott',
      name: 'Rosca Scott',
      muscleGroup: 'Bíceps',
      description:
          'Apoie os braços no banco Scott e flexione os cotovelos sem tirar os braços do apoio. Desça o peso de forma controlada até quase estender os cotovelos.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Barra',
    ),
    GymExercise(
      id: 'def_rosca_inclinada',
      name: 'Rosca Inclinada',
      muscleGroup: 'Bíceps',
      description:
          'Sentado em banco inclinado, mantenha os braços apontados para baixo e flexione os cotovelos sem avançar os ombros, controlando o alongamento.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_rosca_polia',
      name: 'Rosca na Polia',
      muscleGroup: 'Bíceps',
      description:
          'Na polia baixa, mantenha os cotovelos junto ao corpo e flexione os braços levando a barra em direção ao peito sem balançar o tronco.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),

    // Tríceps - variações adicionais
    GymExercise(
      id: 'def_triceps_frances',
      name: 'Tríceps Francês',
      muscleGroup: 'Tríceps',
      description:
          'Segure um halter acima da cabeça com os cotovelos apontados para a frente. Flexione os cotovelos levando o peso atrás da cabeça e estenda novamente.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_triceps_coice',
      name: 'Tríceps Coice',
      muscleGroup: 'Tríceps',
      description:
          'Com o tronco inclinado, mantenha o braço paralelo ao corpo e estenda o cotovelo levando o halter para trás. Retorne sem mover o ombro.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Halteres',
    ),
    GymExercise(
      id: 'def_triceps_barra_v',
      name: 'Tríceps Barra V',
      muscleGroup: 'Tríceps',
      description:
          'Na polia alta, mantenha os cotovelos próximos ao tronco e estenda os braços empurrando a barra V até a contração completa do tríceps.',
      type: 'gym',
      difficulty: 'Iniciante',
      equipment: 'Polia',
    ),

    // Abdômen e core - variações adicionais
    GymExercise(
      id: 'def_crunch_polia',
      name: 'Crunch na Polia',
      muscleGroup: 'Abdômen',
      description:
          'Ajoelhado diante da polia alta, mantenha a corda junto à cabeça e flexione o tronco levando as costelas em direção à pelve sem puxar com os braços.',
      type: 'gym',
      difficulty: 'Intermediário',
      equipment: 'Polia',
    ),
    GymExercise(
      id: 'def_elev_pernas_barra',
      name: 'Elevação de Pernas na Barra',
      muscleGroup: 'Abdômen',
      description:
          'Pendurado na barra, mantenha o tronco estável e eleve as pernas à frente usando o abdômen. Desça sem embalar o corpo.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Barra Fixa',
    ),
    GymExercise(
      id: 'def_russian_twist',
      name: 'Abdominal Russo',
      muscleGroup: 'Abdômen',
      description:
          'Sentado com o tronco levemente inclinado para trás, mantenha o abdômen firme e gire o tronco alternadamente para os lados.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_dead_bug',
      name: 'Dead Bug',
      muscleGroup: 'Abdômen',
      description:
          'Deitado de costas, mantenha a lombar apoiada e estenda alternadamente uma perna e o braço oposto sem perder a posição do core.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Peso Corporal',
    ),

    // ==========================================
    // SEÇÃO DE CALISTENIA (Peso Corporal / Bodyweight)
    // ==========================================
    GymExercise(
      id: 'def_pushup',
      name: 'Flexão de Braço',
      muscleGroup: 'Peito',
      description:
          'Apoiado no chão com as mãos na largura dos ombros e corpo totalmente alinhado da cabeça aos calcanhares. Desça o peito até quase encostar no chão e empurre de volta.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_pullup',
      name: 'Barra Fixa Pronada',
      muscleGroup: 'Costas',
      description:
          'Pendure-se na barra com as mãos em pegada pronada (palmas para a frente). Puxe o corpo verticalmente para cima até que o queixo passe a linha da barra.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Barra Fixa',
    ),
    GymExercise(
      id: 'def_chinup',
      name: 'Barra Fixa Supinada',
      muscleGroup: 'Bíceps',
      description:
          'Pendure-se na barra com as palmas voltadas para você (pegada supinada). Puxe o corpo com foco nos bíceps e costas até passar o queixo.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Barra Fixa',
    ),
    GymExercise(
      id: 'def_dips',
      name: 'Paralelas',
      muscleGroup: 'Tríceps',
      description:
          'Apoiado com as mãos nas barras paralelas suspendendo o corpo. Flexione os cotovelos descendo o corpo até que os braços formem um ângulo de 90 graus e empurre para cima.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Barras Paralelas',
    ),
    GymExercise(
      id: 'def_muscleup',
      name: 'Muscle-Up',
      muscleGroup: 'Costas',
      description:
          'Pendurado na barra, faça uma puxada explosiva arqueando ligeiramente o corpo, realize a transição rápida dos punhos por cima da barra e empurre-se para cima.',
      type: 'calisthenics',
      difficulty: 'Avançado',
      equipment: 'Barra Fixa',
    ),
    GymExercise(
      id: 'def_pistol',
      name: 'Agachamento Pistol',
      muscleGroup: 'Pernas',
      description:
          'De pé em uma única perna, estenda a outra perna à frente. Agache totalmente de forma controlada mantendo o equilíbrio e suba empurrando com a perna de apoio.',
      type: 'calisthenics',
      difficulty: 'Avançado',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_lsit',
      name: 'L-Sit',
      muscleGroup: 'Abdômen',
      description:
          'Apoiado nas paralelas ou no chão, eleve as pernas esticadas paralelas ao chão de modo a manter o corpo em formato de L sustentado pela força do abdômen.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Barras Paralelas',
    ),
    GymExercise(
      id: 'def_plank',
      name: 'Prancha Abdominal',
      muscleGroup: 'Abdômen',
      description:
          'Mantenha os antebraços e pontas dos pés no chão, contraindo o core intensamente e mantendo a coluna reta por tempo sustentado.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_dec_pushup',
      name: 'Flexão Declinada',
      muscleGroup: 'Peito',
      description:
          'Realize flexões de braço convencionais, porém com os pés apoiados em um banco ou plataforma elevada, direcionando a carga para a parte superior do peitoral.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_handstand_pushup',
      name: 'Flexão de Ponta-Cabeça',
      muscleGroup: 'Ombros',
      description:
          'Posicione-se de ponta-cabeça (parada de mão) contra a parede. Flexione os cotovelos até a cabeça quase tocar o chão e empurre vigorosamente para retornar.',
      type: 'calisthenics',
      difficulty: 'Avançado',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_australian_row',
      name: 'Remada Australiana',
      muscleGroup: 'Costas',
      description:
          'Com o corpo inclinado sob uma barra baixa, mantenha tronco e pernas alinhados e puxe o peito em direção à barra aproximando as escápulas.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Barra Fixa',
    ),
    GymExercise(
      id: 'def_body_squat',
      name: 'Agachamento com Peso Corporal',
      muscleGroup: 'Pernas',
      description:
          'Com os pés na largura dos ombros, leve o quadril para trás e para baixo mantendo os joelhos alinhados aos pés. Suba empurrando o chão.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_body_lunge',
      name: 'Afundo Alternado',
      muscleGroup: 'Pernas',
      description:
          'Dê um passo à frente e flexione os joelhos até a perna traseira se aproximar do chão. Retorne e alterne o lado mantendo o tronco estável.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_pike_pushup',
      name: 'Flexão Pike',
      muscleGroup: 'Ombros',
      description:
          'Forme um V invertido com o corpo, flexione os cotovelos levando a cabeça em direção ao chão e empurre de volta mantendo o quadril elevado.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_mountain_climber',
      name: 'Mountain Climber',
      muscleGroup: 'Abdômen',
      description:
          'Em posição de prancha alta, leve os joelhos alternadamente em direção ao peito mantendo quadril e tronco estáveis durante o movimento.',
      type: 'calisthenics',
      difficulty: 'Iniciante',
      equipment: 'Peso Corporal',
    ),
    GymExercise(
      id: 'def_hollow_hold',
      name: 'Hollow Hold',
      muscleGroup: 'Abdômen',
      description:
          'Deitado de costas, pressione a lombar contra o chão e eleve ombros e pernas estendidas, sustentando a posição com o abdômen contraído.',
      type: 'calisthenics',
      difficulty: 'Intermediário',
      equipment: 'Peso Corporal',
    ),
  ];

  List<GymExercise> getAllExercises() {
    final seenIds = <String>{};
    final seenNames = <String>{};
    final list = <GymExercise>[];
    for (final e in _defaultExercises) {
      if (seenIds.add(e.id) && seenNames.add(e.name.trim().toLowerCase())) {
        list.add(e);
      }
    }
    for (final e in _customExercises) {
      if (seenIds.add(e.id) && seenNames.add(e.name.trim().toLowerCase())) {
        list.add(e);
      }
    }
    return list;
  }

  Future<void> loadAll() async {
    await loadCustomExercises();
    await loadSheets();
    await loadHistory();
    await _ensureExerciseCatalogStored();
  }

  Future<void> loadSheets() async {
    final local = LocalStorageService();
    await local.initialize();
    final gym = local.read('gym');
    _sheets.clear();
    final seenIds = <String>{};
    if (gym is Map && gym['sheets'] is List) {
      for (final item in gym['sheets'] as List) {
        if (item is Map) {
          final sheet =
              GymWorkoutSheet.fromJson(Map<String, dynamic>.from(item));
          if (seenIds.add(sheet.id)) {
            _sheets.add(sheet);
          }
        }
      }
    }
  }

  Future<void> loadCustomExercises() async {
    final local = LocalStorageService();
    await local.initialize();
    final gym = local.read('gym');
    _customExercises.clear();
    final seenIds = <String>{};
    final seenNames = <String>{};
    for (final def in _defaultExercises) {
      seenNames.add(def.name.trim().toLowerCase());
    }
    if (gym is Map && gym['customExercises'] is List) {
      for (final item in gym['customExercises'] as List) {
        if (item is Map) {
          final exercise =
              GymExercise.fromJson(Map<String, dynamic>.from(item));
          final normName = exercise.name.trim().toLowerCase();
          if (seenIds.add(exercise.id) && seenNames.add(normName)) {
            _customExercises.add(exercise);
          }
        }
      }
    }
  }

  Future<void> addSheet(GymWorkoutSheet sheet) async {
    _sheets.add(sheet);
    await _persist();
  }

  Future<void> updateSheet(GymWorkoutSheet updatedSheet) async {
    final idx = _sheets.indexWhere((s) => s.id == updatedSheet.id);
    if (idx != -1) {
      _sheets[idx] = updatedSheet;
    }
    await _persist();
  }

  Future<void> deleteSheet(String id) async {
    _sheets.removeWhere((s) => s.id == id);
    await _persist();
  }

  Future<void> addCustomExercise(GymExercise exercise) async {
    _customExercises.add(exercise);
    await _persist();
  }

  Future<void> updateCustomExercise(GymExercise exercise) async {
    final idx = _customExercises.indexWhere((e) => e.id == exercise.id);
    if (idx != -1) {
      _customExercises[idx] = exercise;
    }
    await _persist();
  }

  Future<void> deleteCustomExercise(String id) async {
    _customExercises.removeWhere((e) => e.id == id);
    await _persist();
  }

  // ==========================================
  // TREINOS CONCLUÍDOS - HISTÓRICO
  // ==========================================
  Future<void> loadHistory() async {
    final local = LocalStorageService();
    await local.initialize();
    final gym = local.read('gym');
    _history.clear();
    final seenSignatures = <String>{};
    if (gym is Map && gym['history'] is List) {
      for (final item in gym['history'] as List) {
        if (item is Map) {
          final session =
              TrainingSession.fromJson(Map<String, dynamic>.from(item));
          final sig =
              '${session.sheetId}|${session.completedAt.toIso8601String()}|${session.durationSeconds}';
          if (seenSignatures.add(sig)) {
            _history.add(session);
          }
        }
      }
      _history.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    }
  }

  Future<void> saveToHistory(TrainingSession session) async {
    _history.add(session);
    _history.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    await _persist();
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
        restBetweenSets: 90,
        restBetweenExercises: 120,
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_sup_reto',
            ),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_sup_inc',
            ),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_crossover',
            ),
            sets: [
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_triceps_pulley',
            ),
            sets: [
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_triceps_testa',
            ),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
            ],
          ),
        ],
      ),
      GymWorkoutSheet(
        id: 'pre_abc_b',
        name: 'Treino B - Costas & Bíceps (Hipertrofia)',
        restBetweenSets: 90,
        restBetweenExercises: 120,
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_puxada_alta',
            ),
            sets: [
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_remada_curv',
            ),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_face_pull',
            ),
            sets: [
              GymSet(reps: 15, weight: 0.0),
              GymSet(reps: 15, weight: 0.0),
              GymSet(reps: 12, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_rosca_direta',
            ),
            sets: [
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_rosca_alt',
            ),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
            ],
          ),
        ],
      ),
      GymWorkoutSheet(
        id: 'pre_abc_c',
        name: 'Treino C - Pernas & Ombros (Completo)',
        restBetweenSets: 90,
        restBetweenExercises: 150,
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_agachamento',
            ),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_leg_press',
            ),
            sets: [
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_stiff'),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_panturrilha',
            ),
            sets: [
              GymSet(reps: 15, weight: 0.0),
              GymSet(reps: 15, weight: 0.0),
              GymSet(reps: 12, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_desenv_halt',
            ),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_elev_lateral',
            ),
            sets: [
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
            ],
          ),
        ],
      ),
      GymWorkoutSheet(
        id: 'pre_calist_init',
        name: 'Calistenia Iniciante - Corpo Inteiro',
        restBetweenSets: 90,
        restBetweenExercises: 120,
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_pushup'),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_chinup'),
            sets: [
              GymSet(reps: 6, weight: 0.0),
              GymSet(reps: 5, weight: 0.0),
              GymSet(reps: 4, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_agachamento',
            ), // squat
            sets: [
              GymSet(reps: 15, weight: 0.0),
              GymSet(reps: 15, weight: 0.0),
              GymSet(reps: 15, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_plank'),
            sets: [
              GymSet(reps: 45, weight: 0.0),
              GymSet(reps: 40, weight: 0.0),
              GymSet(reps: 30, weight: 0.0),
            ],
          ),
        ],
      ),
      GymWorkoutSheet(
        id: 'pre_calist_adv',
        name: 'Calistenia Avançada - Força & Habilidade',
        restBetweenSets: 120,
        restBetweenExercises: 150,
        exercises: [
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere(
              (e) => e.id == 'def_muscleup',
            ),
            sets: [
              GymSet(reps: 5, weight: 0.0),
              GymSet(reps: 4, weight: 0.0),
              GymSet(reps: 3, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_dips'),
            sets: [
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 12, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_pullup'),
            sets: [
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 10, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_pistol'),
            sets: [
              GymSet(reps: 8, weight: 0.0),
              GymSet(reps: 8, weight: 0.0),
              GymSet(reps: 6, weight: 0.0),
            ],
          ),
          GymWorkoutExercise(
            exercise: _defaultExercises.firstWhere((e) => e.id == 'def_lsit'),
            sets: [
              GymSet(reps: 20, weight: 0.0),
              GymSet(reps: 15, weight: 0.0),
              GymSet(reps: 15, weight: 0.0),
            ],
          ),
        ],
      ),
    ];
  }

  Future<void> importPresetSheet(GymWorkoutSheet preset) async {
    final exists = _sheets.any(
      (s) => s.name.toLowerCase() == preset.name.toLowerCase(),
    );
    if (!exists) {
      final imported = GymWorkoutSheet(
        id: 'sh_imp_${DateTime.now().millisecondsSinceEpoch}_${preset.id}',
        name: preset.name,
        restBetweenSets: preset.restBetweenSets,
        restBetweenExercises: preset.restBetweenExercises,
        exercises: preset.exercises.map((ex) {
          return GymWorkoutExercise(
            exercise: ex.exercise,
            sets: ex.sets
                .map((s) => GymSet(reps: s.reps, weight: s.weight))
                .toList(),
          );
        }).toList(),
      );
      _sheets.add(imported);
      await _persist();
    }
  }

  Future<void> _persist({bool markDirty = true}) async {
    await LocalStorageService().write('gym', {
      'exerciseCatalogVersion': _exerciseCatalogVersion,
      'systemExercises': _defaultExercises
          .map((exercise) => exercise.toJson())
          .toList(),
      'sheets': _sheets.map((sheet) => sheet.toJson()).toList(),
      'customExercises': _customExercises
          .map((exercise) => exercise.toJson())
          .toList(),
      'history': _history.map((session) => session.toJson()).toList(),
    }, markDirty: markDirty);
  }

  Future<void> _ensureExerciseCatalogStored() async {
    final local = LocalStorageService();
    await local.initialize();
    final gym = local.read('gym');
    if (gym is Map &&
        gym['exerciseCatalogVersion'] == _exerciseCatalogVersion &&
        gym['systemExercises'] is List &&
        (gym['systemExercises'] as List).length == _defaultExercises.length) {
      return;
    }

    // Keep a copy of the immutable system catalog inside the synced gym
    // snapshot. User-created exercises remain separate in `customExercises`,
    // so deleting a custom item cannot be undone by a catalog refresh.
    await _persist();
  }
}
