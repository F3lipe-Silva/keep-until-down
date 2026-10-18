import '../../models/training_plan.dart';
import '../../models/activity_modality.dart';
import '../planos_de_treino/details/data_5km.dart';
import '../planos_de_treino/details/data_run_5km.dart';
import '../planos_de_treino/details/data_bike.dart';
import '../planos_de_treino/details/data_jump_rope.dart';
import '../planos_de_treino/details/data_plank.dart';
import '../planos_de_treino/details/data_push_up.dart';

class CardioPlanInfo {
  final String label;
  final TrainingPlan plan;
  CardioPlanInfo({required this.label, required this.plan});
}

CardioPlanInfo? findPlanByTitle(String? planTitle) {
  if (planTitle == null) return null;
  for (final p in _allCardioPlans) {
    if (p.plan.title == planTitle) return p;
  }
  return null;
}

WorkoutSession? findSessionInPlan(
  TrainingPlan plan,
  int? weekIndex,
  int? sessionIndex,
) {
  if (weekIndex == null || sessionIndex == null) return null;
  if (weekIndex < 0 || weekIndex >= plan.weeks.length) return null;
  final week = plan.weeks[weekIndex];
  if (sessionIndex < 0 || sessionIndex >= week.workouts.length) return null;
  return week.workouts[sessionIndex];
}

List<CardioPlanInfo> getPlansForCardioType(String? cardioType) {
  switch (cardioType) {
    case 'run':
      return [
        CardioPlanInfo(label: 'Fundação 5 km • Corrida', plan: plan5kmCorrida),
      ];
    case 'treadmill':
      return [CardioPlanInfo(label: '5 km na Esteira', plan: plan5km)];
    case 'bike':
      return [
        CardioPlanInfo(label: 'Cardio HIIT Iniciante', plan: planBike),
        CardioPlanInfo(label: 'HIIT Intermediário', plan: planBikeIntermediate),
        CardioPlanInfo(
          label: 'Power Endurance Avançado',
          plan: planBikeAdvanced,
        ),
      ];
    case 'jumprope':
      return [
        CardioPlanInfo(
          label: 'Pular Corda Iniciante',
          plan: planJumpRopeBeginner,
        ),
        CardioPlanInfo(
          label: 'Pular Corda Intermediário',
          plan: planJumpRopeIntermediate,
        ),
        CardioPlanInfo(
          label: 'Pular Corda Avançado',
          plan: planJumpRopeAdvanced,
        ),
      ];
    case 'plank':
      return [
        CardioPlanInfo(label: 'Prancha Iniciante', plan: planPlankBeginner),
        CardioPlanInfo(
          label: 'Prancha Intermediário',
          plan: planPlankIntermediate,
        ),
        CardioPlanInfo(label: 'Prancha Avançado', plan: planPlankAdvanced),
      ];
    case 'pushup':
      return [
        CardioPlanInfo(label: 'Flexão Iniciante', plan: planPushUpBeginner),
        CardioPlanInfo(
          label: 'Flexão Intermediário',
          plan: planPushUpIntermediate,
        ),
        CardioPlanInfo(label: 'Flexão Avançado', plan: planPushUpAdvanced),
      ];
    default:
      return [];
  }
}

ActivityModality cardioTypeToModality(String? cardioType) {
  switch (cardioType) {
    case 'walk':
      return ActivityModality.walk;
    case 'treadmill':
      return ActivityModality.treadmill;
    case 'bike':
      return ActivityModality.stationaryBike;
    case 'plank':
      return ActivityModality.plank;
    case 'jumprope':
      return ActivityModality.jumpRope;
    case 'pushup':
      return ActivityModality.pushUp;
    default:
      return ActivityModality.run;
  }
}

final List<CardioPlanInfo> _allCardioPlans = [
  ...getPlansForCardioType('run'),
  ...getPlansForCardioType('treadmill'),
  ...getPlansForCardioType('bike'),
  ...getPlansForCardioType('jumprope'),
  ...getPlansForCardioType('plank'),
  ...getPlansForCardioType('pushup'),
];
