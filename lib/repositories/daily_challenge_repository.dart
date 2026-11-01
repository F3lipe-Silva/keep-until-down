import '../models/activity_modality.dart';
import '../models/workout.dart';

class DailyChallenge {
  final String title;
  final String description;
  final ActivityModality modality;
  final int bonusXP;
  final bool Function(Workout) checkCompletion;

  DailyChallenge({
    required this.title,
    required this.description,
    required this.modality,
    required this.bonusXP,
    required this.checkCompletion,
  });
}

class DailyChallengeRepository {
  static final DailyChallengeRepository _instance =
      DailyChallengeRepository._internal();
  factory DailyChallengeRepository() => _instance;
  DailyChallengeRepository._internal();

  DailyChallenge getChallengeForDate(DateTime date) {
    // Deterministic index based on date components
    final int daySeed = date.year * 10000 + date.month * 100 + date.day;
    final int index = daySeed % 7;

    switch (index) {
      case 0:
        return DailyChallenge(
          title: 'Sobrevivência na Prancha',
          description: 'Prancha isométrica por pelo menos 3 minutos (180s).',
          modality: ActivityModality.plank,
          bonusXP: 300,
          checkCompletion: (w) =>
              w.modality == ActivityModality.plank && w.totalSeconds >= 180,
        );
      case 1:
        return DailyChallenge(
          title: 'Velocista do Asfalto',
          description: 'Corra uma distância de pelo menos 3.0 km.',
          modality: ActivityModality.run,
          bonusXP: 400,
          checkCompletion: (w) =>
              w.modality == ActivityModality.run && (w.distance ?? 0.0) >= 3.0,
        );
      case 2:
        return DailyChallenge(
          title: 'Ritmo Sem Parar',
          description: 'Conclua pelo menos 150 repetições de Corda.',
          modality: ActivityModality.jumpRope,
          bonusXP: 300,
          checkCompletion: (w) =>
              w.modality == ActivityModality.jumpRope &&
              (w.intervalsCompleted ?? 0) >= 150,
        );
      case 3:
        return DailyChallenge(
          title: 'Monstro das Flexões',
          description: 'Conclua pelo menos 40 repetições de Calistenia.',
          modality: ActivityModality.pushUp,
          bonusXP: 350,
          checkCompletion: (w) =>
              w.modality == ActivityModality.pushUp &&
              (w.intervalsCompleted ?? 0) >= 40,
        );
      case 4:
        return DailyChallenge(
          title: 'Superação na Academia',
          description: 'Conclua pelo menos 12 séries totais na Academia.',
          modality: ActivityModality.gym,
          bonusXP: 400,
          checkCompletion: (w) =>
              w.modality == ActivityModality.gym &&
              (w.intervalsCompleted ?? 0) >= 12,
        );
      case 5:
        return DailyChallenge(
          title: 'Giro de Resistência',
          description: 'Pedale por pelo menos 15 minutos (900s) na Bicicleta.',
          modality: ActivityModality.stationaryBike,
          bonusXP: 350,
          checkCompletion: (w) =>
              w.modality == ActivityModality.stationaryBike &&
              w.totalSeconds >= 900,
        );
      case 6:
      default:
        return DailyChallenge(
          title: 'Caminhada de Foco',
          description: 'Caminhe uma distância de pelo menos 4.0 km.',
          modality: ActivityModality.walk,
          bonusXP: 300,
          checkCompletion: (w) =>
              w.modality == ActivityModality.walk && (w.distance ?? 0.0) >= 4.0,
        );
    }
  }

  bool isChallengeCompletedForDate(DateTime date, List<Workout> workouts) {
    final challenge = getChallengeForDate(date);
    for (var w in workouts) {
      if (w.date.year == date.year &&
          w.date.month == date.month &&
          w.date.day == date.day) {
        if (challenge.checkCompletion(w)) {
          return true;
        }
      }
    }
    return false;
  }
}
