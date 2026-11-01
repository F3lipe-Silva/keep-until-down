import '../models/activity_modality.dart';
import 'workout_repository.dart';
import 'profile_repository.dart';

class RankNode {
  final String id;
  final String title;
  final String description;
  final double x;
  final double y;
  final Map<ActivityModality, int> requirements;
  final String
  category; // 'run', 'walk', 'bike', 'plank', 'jumprope', 'calis', 'gym', 'hybrid', 'start'
  final List<String> connections;

  RankNode({
    required this.id,
    required this.title,
    required this.description,
    required this.x,
    required this.y,
    required this.requirements,
    required this.category,
    required this.connections,
  });
}

class RankRepository {
  static final RankRepository _instance = RankRepository._internal();
  factory RankRepository() => _instance;
  RankRepository._internal();

  int getModalityXP(ActivityModality modality) {
    int total = 0;
    for (var w in WorkoutRepository().workouts) {
      if (w.modality == modality) {
        total += ProfileRepository.calculateWorkoutXP(w);
      }
    }
    return total;
  }

  Map<ActivityModality, int> getModalityXPs() {
    final map = <ActivityModality, int>{};
    for (var m in ActivityModality.values) {
      map[m] = getModalityXP(m);
    }
    return map;
  }

  bool isNodeUnlocked(RankNode node) {
    if (node.id == 'start') return true;
    final xps = getModalityXPs();
    for (var entry in node.requirements.entries) {
      final currentXP = xps[entry.key] ?? 0;
      if (currentXP < entry.value) {
        return false;
      }
    }
    return true;
  }

  List<RankNode> getNodes() {
    return [
      // Start
      RankNode(
        id: 'start',
        title: 'Novato',
        description:
            'Ponto de partida da sua jornada como atleta. Conclua treinos para ramificar.',
        x: 0,
        y: 0,
        requirements: {},
        category: 'start',
        connections: [
          'run_t1',
          'walk_t1',
          'bike_t1',
          'jumprope_t1',
          'plank_t1',
          'calis_t1',
          'gym_t1',
        ],
      ),

      // BRANCH 1: Corredor (Run)
      RankNode(
        id: 'run_t1',
        title: 'Corredor de Bairro',
        description: 'Atingiu a marca inicial nas corridas.',
        x: 0,
        y: -200,
        requirements: {ActivityModality.run: 200},
        category: 'run',
        connections: [
          'start',
          'run_t2',
          'hybrid_run_gym_t1',
          'hybrid_run_walk_t1',
        ],
      ),
      RankNode(
        id: 'run_t2',
        title: 'Veloz do Asfalto',
        description: 'Seu ritmo e distância estão se solidificando.',
        x: 0,
        y: -400,
        requirements: {ActivityModality.run: 800},
        category: 'run',
        connections: [
          'run_t1',
          'run_t3',
          'hybrid_run_gym_t2',
          'hybrid_run_walk_t2',
        ],
      ),
      RankNode(
        id: 'run_t3',
        title: 'Maratonista Incansável',
        description: 'Você domina longas distâncias com facilidade.',
        x: 0,
        y: -600,
        requirements: {ActivityModality.run: 2500},
        category: 'run',
        connections: [
          'run_t2',
          'run_t4',
          'hybrid_run_gym_t3',
          'hybrid_run_walk_t3',
        ],
      ),
      RankNode(
        id: 'run_t4',
        title: 'Campeão das Pistas',
        description: 'Seu nome é temido nas retas e curvas da corrida.',
        x: 0,
        y: -800,
        requirements: {ActivityModality.run: 6000},
        category: 'run',
        connections: ['run_t3', 'run_t5'],
      ),
      RankNode(
        id: 'run_t5',
        title: 'Lenda das Passadas',
        description: 'Sua corrida desafia os limites do próprio tempo.',
        x: 0,
        y: -1000,
        requirements: {ActivityModality.run: 15000},
        category: 'run',
        connections: ['run_t4'],
      ),

      // BRANCH 2: Caminhador (Walk)
      RankNode(
        id: 'walk_t1',
        title: 'Caminhante Urbano',
        description: 'Primeiros passos em direção a uma rotina ativa.',
        x: 156,
        y: -124,
        requirements: {ActivityModality.walk: 200},
        category: 'walk',
        connections: [
          'start',
          'walk_t2',
          'hybrid_run_walk_t1',
          'hybrid_walk_bike_t1',
        ],
      ),
      RankNode(
        id: 'walk_t2',
        title: 'Trilheiro do Fim de Semana',
        description: 'Nenhum caminho plano ou trilha te impede de seguir.',
        x: 312,
        y: -248,
        requirements: {ActivityModality.walk: 800},
        category: 'walk',
        connections: [
          'walk_t1',
          'walk_t3',
          'hybrid_run_walk_t2',
          'hybrid_walk_bike_t2',
        ],
      ),
      RankNode(
        id: 'walk_t3',
        title: 'Explorador de Horizontes',
        description: 'Você caminha por horas descobrindo novos limites.',
        x: 468,
        y: -372,
        requirements: {ActivityModality.walk: 2500},
        category: 'walk',
        connections: [
          'walk_t2',
          'walk_t4',
          'hybrid_run_walk_t3',
          'hybrid_walk_bike_t3',
        ],
      ),
      RankNode(
        id: 'walk_t4',
        title: 'Peregrino Devoto',
        description: 'O movimento constante é sua filosofia de vida.',
        x: 624,
        y: -496,
        requirements: {ActivityModality.walk: 6000},
        category: 'walk',
        connections: ['walk_t3', 'walk_t5'],
      ),
      RankNode(
        id: 'walk_t5',
        title: 'Nômade Lendário',
        description: 'Sua sola do pé é feita de aço; o mundo é seu quintal.',
        x: 780,
        y: -620,
        requirements: {ActivityModality.walk: 15000},
        category: 'walk',
        connections: ['walk_t4'],
      ),

      // BRANCH 3: Bicicleta (stationaryBike)
      RankNode(
        id: 'bike_t1',
        title: 'Pedalador de Fim de Tarde',
        description: 'Acelerando os primeiros giros no pedal.',
        x: 196,
        y: 44,
        requirements: {ActivityModality.stationaryBike: 200},
        category: 'bike',
        connections: [
          'start',
          'bike_t2',
          'hybrid_walk_bike_t1',
          'hybrid_bike_jump_t1',
        ],
      ),
      RankNode(
        id: 'bike_t2',
        title: 'Giro Constante',
        description: 'Massa muscular nas pernas ativada. Cadência alta.',
        x: 392,
        y: 88,
        requirements: {ActivityModality.stationaryBike: 800},
        category: 'bike',
        connections: [
          'bike_t1',
          'bike_t3',
          'hybrid_walk_bike_t2',
          'hybrid_bike_jump_t2',
        ],
      ),
      RankNode(
        id: 'bike_t3',
        title: 'Destruidor de Volantes',
        description: 'Resistência extrema no pedal estacionário.',
        x: 588,
        y: 132,
        requirements: {ActivityModality.stationaryBike: 2500},
        category: 'bike',
        connections: [
          'bike_t2',
          'bike_t4',
          'hybrid_walk_bike_t3',
          'hybrid_bike_jump_t3',
        ],
      ),
      RankNode(
        id: 'bike_t4',
        title: 'Cavalaria Pesada',
        description: 'Pernas de titânio. Velocidade implacável.',
        x: 784,
        y: 176,
        requirements: {ActivityModality.stationaryBike: 6000},
        category: 'bike',
        connections: ['bike_t3', 'bike_t5'],
      ),
      RankNode(
        id: 'bike_t5',
        title: 'Turbina a Vapor',
        description: 'Giro de pernas infinito. A lenda do ciclismo.',
        x: 980,
        y: 220,
        requirements: {ActivityModality.stationaryBike: 15000},
        category: 'bike',
        connections: ['bike_t4'],
      ),

      // BRANCH 4: Pular Corda (jumpRope)
      RankNode(
        id: 'jumprope_t1',
        title: 'Saltador Aprendiz',
        description: 'Coordenando os primeiros pulos e batidas.',
        x: 86,
        y: 180,
        requirements: {ActivityModality.jumpRope: 200},
        category: 'jumprope',
        connections: [
          'start',
          'jumprope_t2',
          'hybrid_bike_jump_t1',
          'hybrid_jump_plank_t1',
        ],
      ),
      RankNode(
        id: 'jumprope_t2',
        title: 'Corda Veloz',
        description: 'Movimentos fluídos e velocidade constante.',
        x: 172,
        y: 360,
        requirements: {ActivityModality.jumpRope: 800},
        category: 'jumprope',
        connections: [
          'jumprope_t1',
          'jumprope_t3',
          'hybrid_bike_jump_t2',
          'hybrid_jump_plank_t2',
        ],
      ),
      RankNode(
        id: 'jumprope_t3',
        title: 'Dançarino das Cordas',
        description: 'Pulando em ritmos variados, double-unders fáceis.',
        x: 258,
        y: 540,
        requirements: {ActivityModality.jumpRope: 2500},
        category: 'jumprope',
        connections: [
          'jumprope_t2',
          'jumprope_t4',
          'hybrid_bike_jump_t3',
          'hybrid_jump_plank_t3',
        ],
      ),
      RankNode(
        id: 'jumprope_t4',
        title: 'Ritmo Supersônico',
        description: 'Seus pés mal tocam o chão. Agilidade máxima.',
        x: 344,
        y: 720,
        requirements: {ActivityModality.jumpRope: 6000},
        category: 'jumprope',
        connections: ['jumprope_t3', 'jumprope_t5'],
      ),
      RankNode(
        id: 'jumprope_t5',
        title: 'Mestre do Vento',
        description: 'Corda invisível de tão rápida. Flutuação pura.',
        x: 430,
        y: 900,
        requirements: {ActivityModality.jumpRope: 15000},
        category: 'jumprope',
        connections: ['jumprope_t4'],
      ),

      // BRANCH 5: Prancha (plank)
      RankNode(
        id: 'plank_t1',
        title: 'Núcleo de Bronze',
        description: 'Mantendo a postura nos primeiros minutos.',
        x: -86,
        y: 180,
        requirements: {ActivityModality.plank: 200},
        category: 'plank',
        connections: [
          'start',
          'plank_t2',
          'hybrid_jump_plank_t1',
          'hybrid_plank_calis_t1',
        ],
      ),
      RankNode(
        id: 'plank_t2',
        title: 'Estabilidade Firme',
        description: 'Seu core começa a agir como um escudo real.',
        x: -172,
        y: 360,
        requirements: {ActivityModality.plank: 800},
        category: 'plank',
        connections: [
          'plank_t1',
          'plank_t3',
          'hybrid_jump_plank_t2',
          'hybrid_plank_calis_t2',
        ],
      ),
      RankNode(
        id: 'plank_t3',
        title: 'Muralha de Ferro',
        description: 'Isometria de aço. O tempo passa e você não cai.',
        x: -258,
        y: 540,
        requirements: {ActivityModality.plank: 2500},
        category: 'plank',
        connections: [
          'plank_t2',
          'plank_t4',
          'hybrid_jump_plank_t3',
          'hybrid_plank_calis_t3',
        ],
      ),
      RankNode(
        id: 'plank_t4',
        title: 'Pilar do Templo',
        description: 'Suporte inabalável. Resistência sobre-humana.',
        x: -344,
        y: 720,
        requirements: {ActivityModality.plank: 6000},
        category: 'plank',
        connections: ['plank_t3', 'plank_t5'],
      ),
      RankNode(
        id: 'plank_t5',
        title: 'Gravidade Resistente',
        description: 'Sua mente domina a fadiga corporal de forma lendária.',
        x: -430,
        y: 900,
        requirements: {ActivityModality.plank: 15000},
        category: 'plank',
        connections: ['plank_t4'],
      ),

      // BRANCH 6: Calistenia (pushUp)
      RankNode(
        id: 'calis_t1',
        title: 'Calistênico Iniciante',
        description: 'Controlando o próprio peso em flexões.',
        x: -196,
        y: 44,
        requirements: {ActivityModality.pushUp: 200},
        category: 'calis',
        connections: [
          'start',
          'calis_t2',
          'hybrid_plank_calis_t1',
          'hybrid_calis_gym_t1',
        ],
      ),
      RankNode(
        id: 'calis_t2',
        title: 'Mestre das Flexões',
        description: 'Variações avançadas de flexões dominadas com vigor.',
        x: -392,
        y: 88,
        requirements: {ActivityModality.pushUp: 800},
        category: 'calis',
        connections: [
          'calis_t1',
          'calis_t3',
          'hybrid_plank_calis_t2',
          'hybrid_calis_gym_t2',
        ],
      ),
      RankNode(
        id: 'calis_t3',
        title: 'Acrobata da Gravidade',
        description: 'Explosividade e força no solo corporal.',
        x: -588,
        y: 132,
        requirements: {ActivityModality.pushUp: 2500},
        category: 'calis',
        connections: [
          'calis_t2',
          'calis_t4',
          'hybrid_plank_calis_t3',
          'hybrid_calis_gym_t3',
        ],
      ),
      RankNode(
        id: 'calis_t4',
        title: 'Titã do Peso Corporal',
        description: 'Controle absoluto de cada músculo suspenso no ar.',
        x: -784,
        y: 176,
        requirements: {ActivityModality.pushUp: 6000},
        category: 'calis',
        connections: ['calis_t3', 'calis_t5'],
      ),
      RankNode(
        id: 'calis_t5',
        title: 'Mestre da Calistenia Suprema',
        description: 'A gravidade é apenas uma sugestão para você.',
        x: -980,
        y: 220,
        requirements: {ActivityModality.pushUp: 15000},
        category: 'calis',
        connections: ['calis_t4'],
      ),

      // BRANCH 7: Academia (gym)
      RankNode(
        id: 'gym_t1',
        title: 'Iniciante da Maromba',
        description: 'Aprendeu a rotina de séries e repetições na academia.',
        x: -156,
        y: -124,
        requirements: {ActivityModality.gym: 200},
        category: 'gym',
        connections: [
          'start',
          'gym_t2',
          'hybrid_calis_gym_t1',
          'hybrid_run_gym_t1',
        ],
      ),
      RankNode(
        id: 'gym_t2',
        title: 'Rato de Academia',
        description: 'Frequência pesada. Os pesos estão aumentando.',
        x: -312,
        y: -248,
        requirements: {ActivityModality.gym: 800},
        category: 'gym',
        connections: [
          'gym_t1',
          'gym_t3',
          'hybrid_calis_gym_t2',
          'hybrid_run_gym_t2',
        ],
      ),
      RankNode(
        id: 'gym_t3',
        title: 'Esculpido em Aço',
        description: 'Massa muscular e cargas de respeito consolidadas.',
        x: -468,
        y: -372,
        requirements: {ActivityModality.gym: 2500},
        category: 'gym',
        connections: [
          'gym_t2',
          'gym_t4',
          'hybrid_calis_gym_t3',
          'hybrid_run_gym_t3',
        ],
      ),
      RankNode(
        id: 'gym_t4',
        title: 'Monstro de Ferro',
        description: 'Força extrema em supino, agachamento e terra.',
        x: -624,
        y: -496,
        requirements: {ActivityModality.gym: 6000},
        category: 'gym',
        connections: ['gym_t3', 'gym_t5'],
      ),
      RankNode(
        id: 'gym_t5',
        title: 'Colosso Indestrutível',
        description: 'Os halteres mais pesados te obedecem cegamente.',
        x: -780,
        y: -620,
        requirements: {ActivityModality.gym: 15000},
        category: 'gym',
        connections: ['gym_t4'],
      ),

      // HYBRIDS

      // Hybrid 1: Run + Gym
      RankNode(
        id: 'hybrid_run_gym_t1',
        title: 'Atleta Híbrido',
        description: 'Unindo a resistência cardiovascular com a força pura.',
        x: -78,
        y: -162,
        requirements: {ActivityModality.run: 300, ActivityModality.gym: 300},
        category: 'hybrid',
        connections: ['run_t1', 'gym_t1', 'hybrid_run_gym_t2'],
      ),
      RankNode(
        id: 'hybrid_run_gym_t2',
        title: 'Predador Funcional',
        description:
            'Forte o suficiente para levantar pesos, rápido o suficiente para correr.',
        x: -156,
        y: -324,
        requirements: {ActivityModality.run: 1500, ActivityModality.gym: 1500},
        category: 'hybrid',
        connections: [
          'run_t2',
          'gym_t2',
          'hybrid_run_gym_t1',
          'hybrid_run_gym_t3',
        ],
      ),
      RankNode(
        id: 'hybrid_run_gym_t3',
        title: 'Guerreiro de Ferro e Asfalto',
        description:
            'Um tanque com motor de carro esportivo. Capacidade física absoluta.',
        x: -234,
        y: -486,
        requirements: {ActivityModality.run: 4000, ActivityModality.gym: 4000},
        category: 'hybrid',
        connections: ['run_t3', 'gym_t3', 'hybrid_run_gym_t2'],
      ),

      // Hybrid 2: Run + Walk
      RankNode(
        id: 'hybrid_run_walk_t1',
        title: 'Andarilho do Asfalto',
        description: 'Mistura constante de passadas vigorosas e ritmos fortes.',
        x: 78,
        y: -162,
        requirements: {ActivityModality.run: 300, ActivityModality.walk: 300},
        category: 'hybrid',
        connections: ['run_t1', 'walk_t1', 'hybrid_run_walk_t2'],
      ),
      RankNode(
        id: 'hybrid_run_walk_t2',
        title: 'Guia de Trilhas Rápidas',
        description:
            'Explora florestas e montanhas alternando entre corrida e marcha.',
        x: 156,
        y: -324,
        requirements: {ActivityModality.run: 1500, ActivityModality.walk: 1500},
        category: 'hybrid',
        connections: [
          'run_t2',
          'walk_t2',
          'hybrid_run_walk_t1',
          'hybrid_run_walk_t3',
        ],
      ),
      RankNode(
        id: 'hybrid_run_walk_t3',
        title: 'Guardião da Estrada Sem Fim',
        description:
            'O cansaço simplesmente não faz sentido para você na estrada.',
        x: 234,
        y: -486,
        requirements: {ActivityModality.run: 4000, ActivityModality.walk: 4000},
        category: 'hybrid',
        connections: ['run_t3', 'walk_t3', 'hybrid_run_walk_t2'],
      ),

      // Hybrid 3: Walk + Bike
      RankNode(
        id: 'hybrid_walk_bike_t1',
        title: 'Explorador Ecológico',
        description: 'Mobilidade verde ativa. Pés e pedais em harmonia.',
        x: 176,
        y: -40,
        requirements: {
          ActivityModality.walk: 300,
          ActivityModality.stationaryBike: 300,
        },
        category: 'hybrid',
        connections: ['walk_t1', 'bike_t1', 'hybrid_walk_bike_t2'],
      ),
      RankNode(
        id: 'hybrid_walk_bike_t2',
        title: 'Viajante Verde',
        description:
            'Fôlego incomparável em marchas e pedais de longa duração.',
        x: 352,
        y: -80,
        requirements: {
          ActivityModality.walk: 1500,
          ActivityModality.stationaryBike: 1500,
        },
        category: 'hybrid',
        connections: [
          'walk_t2',
          'bike_t2',
          'hybrid_walk_bike_t1',
          'hybrid_walk_bike_t3',
        ],
      ),
      RankNode(
        id: 'hybrid_walk_bike_t3',
        title: 'Senhor dos Trilhos e Rodas',
        description: 'Você cruza continentes inteiros a pé ou sobre rodas.',
        x: 528,
        y: -120,
        requirements: {
          ActivityModality.walk: 4000,
          ActivityModality.stationaryBike: 4000,
        },
        category: 'hybrid',
        connections: ['walk_t3', 'bike_t3', 'hybrid_walk_bike_t2'],
      ),

      // Hybrid 4: Bike + Jump Rope
      RankNode(
        id: 'hybrid_bike_jump_t1',
        title: 'Ritmo Cardiovascular',
        description: 'O giro das pernas acompanha o ritmo de salto.',
        x: 141,
        y: 112,
        requirements: {
          ActivityModality.stationaryBike: 300,
          ActivityModality.jumpRope: 300,
        },
        category: 'hybrid',
        connections: ['bike_t1', 'jumprope_t1', 'hybrid_bike_jump_t2'],
      ),
      RankNode(
        id: 'hybrid_bike_jump_t2',
        title: 'Motor de Turbina',
        description: 'Capacidade pulmonar expandida. Salta e pedala sem suar.',
        x: 282,
        y: 224,
        requirements: {
          ActivityModality.stationaryBike: 1500,
          ActivityModality.jumpRope: 1500,
        },
        category: 'hybrid',
        connections: [
          'bike_t2',
          'jumprope_t2',
          'hybrid_bike_jump_t1',
          'hybrid_bike_jump_t3',
        ],
      ),
      RankNode(
        id: 'hybrid_bike_jump_t3',
        title: 'Dínamo Eletromagnético',
        description: 'Sua frequência cardíaca é uma máquina estável perfeita.',
        x: 423,
        y: 336,
        requirements: {
          ActivityModality.stationaryBike: 4000,
          ActivityModality.jumpRope: 4000,
        },
        category: 'hybrid',
        connections: ['bike_t3', 'jumprope_t3', 'hybrid_bike_jump_t2'],
      ),

      // Hybrid 5: Jump Rope + Plank
      RankNode(
        id: 'hybrid_jump_plank_t1',
        title: 'Mola Blindada',
        description: 'Absorvendo impacto do salto com um core super estável.',
        x: 0,
        y: 180,
        requirements: {
          ActivityModality.jumpRope: 300,
          ActivityModality.plank: 300,
        },
        category: 'hybrid',
        connections: ['jumprope_t1', 'plank_t1', 'hybrid_jump_plank_t2'],
      ),
      RankNode(
        id: 'hybrid_jump_plank_t2',
        title: 'Ritmo Resistente',
        description: 'Tensão isométrica com explosão de saltos sincronizada.',
        x: 0,
        y: 360,
        requirements: {
          ActivityModality.jumpRope: 1500,
          ActivityModality.plank: 1500,
        },
        category: 'hybrid',
        connections: [
          'jumprope_t2',
          'plank_t2',
          'hybrid_jump_plank_t1',
          'hybrid_jump_plank_t3',
        ],
      ),
      RankNode(
        id: 'hybrid_jump_plank_t3',
        title: 'Metrônomo Inquebrável',
        description:
            'Seu core e pernas trabalham como relógio suíço de titânio.',
        x: 0,
        y: 540,
        requirements: {
          ActivityModality.jumpRope: 4000,
          ActivityModality.plank: 4000,
        },
        category: 'hybrid',
        connections: ['jumprope_t3', 'plank_t3', 'hybrid_jump_plank_t2'],
      ),

      // Hybrid 6: Plank + Calistenia
      RankNode(
        id: 'hybrid_plank_calis_t1',
        title: 'Núcleo Blindado',
        description: 'A base sólida para qualquer movimento com peso corporal.',
        x: -141,
        y: 112,
        requirements: {
          ActivityModality.plank: 300,
          ActivityModality.pushUp: 300,
        },
        category: 'hybrid',
        connections: ['plank_t1', 'calis_t1', 'hybrid_plank_calis_t2'],
      ),
      RankNode(
        id: 'hybrid_plank_calis_t2',
        title: 'Muralha Humana',
        description: 'Postura inabalável in prancha e flexões ultra pesadas.',
        x: -282,
        y: 224,
        requirements: {
          ActivityModality.plank: 1500,
          ActivityModality.pushUp: 1500,
        },
        category: 'hybrid',
        connections: [
          'plank_t2',
          'calis_t2',
          'hybrid_plank_calis_t1',
          'hybrid_plank_calis_t3',
        ],
      ),
      RankNode(
        id: 'hybrid_plank_calis_t3',
        title: 'Gravidade Zero Absoluta',
        description:
            'Sua estabilidade corporal permite manter qualquer posição no espaço.',
        x: -423,
        y: 336,
        requirements: {
          ActivityModality.plank: 4000,
          ActivityModality.pushUp: 4000,
        },
        category: 'hybrid',
        connections: ['plank_t3', 'calis_t3', 'hybrid_plank_calis_t2'],
      ),

      // Hybrid 7: Calistenia + Gym
      RankNode(
        id: 'hybrid_calis_gym_t1',
        title: 'Escultor Corporal',
        description:
            'Combinando pesos de academia com o controle do peso corporal.',
        x: -176,
        y: -40,
        requirements: {ActivityModality.pushUp: 300, ActivityModality.gym: 300},
        category: 'hybrid',
        connections: ['calis_t1', 'gym_t1', 'hybrid_calis_gym_t2'],
      ),
      RankNode(
        id: 'hybrid_calis_gym_t2',
        title: 'Mestre da Sobrecarga',
        description:
            'Força e controle estético trabalham juntos de forma explosiva.',
        x: -352,
        y: -80,
        requirements: {
          ActivityModality.pushUp: 1500,
          ActivityModality.gym: 1500,
        },
        category: 'hybrid',
        connections: [
          'calis_t2',
          'gym_t2',
          'hybrid_calis_gym_t1',
          'hybrid_calis_gym_t3',
        ],
      ),
      RankNode(
        id: 'hybrid_calis_gym_t3',
        title: 'Colosso Estético Absoluto',
        description:
            'O físico perfeito que alia a flexibilidade com força bruta insana.',
        x: -528,
        y: -120,
        requirements: {
          ActivityModality.pushUp: 4000,
          ActivityModality.gym: 4000,
        },
        category: 'hybrid',
        connections: ['calis_t3', 'gym_t3', 'hybrid_calis_gym_t2'],
      ),
    ];
  }

  RankRecommendation? getClosestLockedRank() {
    final lockedNodes = getNodes().where((n) => !isNodeUnlocked(n)).toList();
    if (lockedNodes.isEmpty) return null;

    RankRecommendation? bestRec;
    double highestProgress = -1.0;

    for (var node in lockedNodes) {
      if (node.requirements.isEmpty) continue;

      int totalRequired = 0;
      int totalCurrent = 0;
      final missing = <ActivityModality, int>{};

      for (var entry in node.requirements.entries) {
        final req = entry.value;
        final curr = getModalityXP(entry.key);
        totalRequired += req;
        totalCurrent += curr.clamp(0, req);
        if (curr < req) {
          missing[entry.key] = req - curr;
        }
      }

      final progress = totalRequired > 0 ? totalCurrent / totalRequired : 0.0;
      if (progress > highestProgress && progress < 1.0) {
        highestProgress = progress;
        bestRec = RankRecommendation(
          node: node,
          progressFraction: progress,
          missingXP: missing,
        );
      }
    }

    return bestRec;
  }
}

class RankRecommendation {
  final RankNode node;
  final double progressFraction;
  final Map<ActivityModality, int> missingXP;

  RankRecommendation({
    required this.node,
    required this.progressFraction,
    required this.missingXP,
  });
}
