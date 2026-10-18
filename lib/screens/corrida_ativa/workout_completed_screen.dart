import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../theme/app_theme.dart';
import '../../models/workout.dart';
import '../../models/activity_modality.dart';
import '../../widgets/workout_stats_views.dart';
import '../../repositories/profile_repository.dart';
import '../../repositories/daily_challenge_repository.dart';
import '../../repositories/workout_repository.dart';

class WorkoutCompletedScreen extends StatelessWidget {
  final Workout workout;

  const WorkoutCompletedScreen({super.key, required this.workout});

  String _formatDate(DateTime date) {
    final weekday = [
      'Segunda-feira',
      'Terça-feira',
      'Quarta-feira',
      'Quinta-feira',
      'Sexta-feira',
      'Sábado',
      'Domingo',
    ][date.weekday - 1];
    final month = [
      'Jan',
      'Fev',
      'Mar',
      'Abr',
      'Mai',
      'Jun',
      'Jul',
      'Ago',
      'Set',
      'Out',
      'Nov',
      'Dez',
    ][date.month - 1];
    return '$weekday, ${date.day} de $month • ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _calculateAveragePace(double? distanceKm, int totalSeconds) {
    if (distanceKm == null || distanceKm < 0.05) return '--:--';
    final paceDecimal = (totalSeconds / 60.0) / distanceKm;
    final minutes = paceDecimal.floor();
    final seconds = ((paceDecimal - minutes) * 60).round();
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String _calculateCalories(Workout workout) {
    if (workout.modality == ActivityModality.stationaryBike) {
      return (workout.totalSeconds * 0.15).toStringAsFixed(0);
    }
    if (workout.modality == ActivityModality.plank) {
      return (workout.totalSeconds * 0.08).toStringAsFixed(0);
    }
    if (workout.modality == ActivityModality.jumpRope) {
      return (workout.totalSeconds * 0.20).toStringAsFixed(0);
    }
    if (workout.modality == ActivityModality.pushUp) {
      return (workout.totalSeconds * 0.10).toStringAsFixed(0);
    }
    if (workout.modality == ActivityModality.gym) {
      return (workout.totalSeconds * 0.12).toStringAsFixed(0);
    }
    final distanceKm = workout.distance;
    if (distanceKm == null || distanceKm < 0.05) return '0';
    return (distanceKm * 65.0).toStringAsFixed(0);
  }

  void _showLevelUpDialog(BuildContext context, int newLevel) {
    // Play celebratory haptic feedback sequence
    HapticFeedback.vibrate();
    Future.delayed(
      const Duration(milliseconds: 120),
      () => HapticFeedback.mediumImpact(),
    );
    Future.delayed(
      const Duration(milliseconds: 240),
      () => HapticFeedback.heavyImpact(),
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 700),
        curve: Curves.elasticOut,
        builder: (context, value, child) {
          return Transform.scale(
            scale: 0.8 + (0.2 * value),
            child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
          );
        },
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.primaryContainer, width: 2.0),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryContainer.withValues(alpha: 0.25),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primaryContainer.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: AppColors.primaryContainer,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'LEVEL UP!',
                  style: TextStyle(
                    fontFamily: 'Anybody',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: AppColors.primaryContainer,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'PARABÉNS, VOCÊ EVOLUIU!',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Seu novo nível de atleta é:',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.outlineVariant.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    'NÍVEL $newLevel',
                    style: const TextStyle(
                      fontFamily: 'Anybody',
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Novas especializações e títulos foram liberados na sua Constelação de Atleta. Acesse o seu Perfil para ativá-los!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryContainer,
                      foregroundColor: AppColors.onPrimaryFixed,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'REIVINDICAR GLÓRIA',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final xpEarned = ProfileRepository.calculateWorkoutXP(workout);
    final hasPath = workout.path.isNotEmpty;
    final distanceVal = workout.distance ?? 0.0;
    final paceStr = _calculateAveragePace(
      workout.distance,
      workout.totalSeconds,
    );

    final currentXP = ProfileRepository().totalXP;
    int challengeXP = 0;
    if (DailyChallengeRepository().isChallengeCompletedForDate(
      workout.date,
      WorkoutRepository().workouts,
    )) {
      final challenge = DailyChallengeRepository().getChallengeForDate(
        workout.date,
      );
      if (challenge.checkCompletion(workout)) {
        challengeXP = challenge.bonusXP;
      }
    }
    final previousXP = currentXP - xpEarned - challengeXP;
    final currentLevel = ProfileRepository.calculateLevelForXP(currentXP);
    final previousLevel = ProfileRepository.calculateLevelForXP(previousXP);
    final didLevelUp = currentLevel > previousLevel;

    if (didLevelUp) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showLevelUpDialog(context, currentLevel);
      });
    }

    // Duration format H:M:S or M:S
    final hours = workout.totalSeconds ~/ 3600;
    final minutes = (workout.totalSeconds % 3600) ~/ 60;
    final seconds = workout.totalSeconds % 60;
    final durationStr = workout.completedManually
        ? '--'
        : hours > 0
        ? '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}'
        : '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    final isBike = workout.modality == ActivityModality.stationaryBike;
    final isPlank = workout.modality == ActivityModality.plank;
    final isJumpRope = workout.modality == ActivityModality.jumpRope;
    final isPushUp = workout.modality == ActivityModality.pushUp;
    final isGym = workout.modality == ActivityModality.gym;

    final speedOrPaceLabel = (isPlank || isJumpRope || isPushUp || isGym)
        ? 'RITMO'
        : (isBike ? 'VELOCIDADE MÉDIA' : 'RITMO MÉDIO (PACE)');
    final speedOrPaceValue =
        workout.completedManually ||
            (isPlank || isJumpRope || isPushUp || isGym)
        ? '--'
        : (isBike
              ? ((workout.distance ?? 0.0) < 0.01 || workout.totalSeconds < 10
                    ? '--'
                    : ((workout.distance ?? 0.0) / workout.totalSeconds * 3600)
                          .toStringAsFixed(1))
              : paceStr);
    final speedOrPaceUnit =
        workout.completedManually ||
            (isPlank || isJumpRope || isPushUp || isGym)
        ? ''
        : (isBike ? 'km/h' : '/km');
    final caloriesStr = _calculateCalories(workout);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 60),

            // Completion Header
            Icon(
              workout.modality == ActivityModality.plank ||
                      workout.modality == ActivityModality.gym
                  ? Icons.fitness_center
                  : (workout.modality == ActivityModality.jumpRope
                        ? Icons.bolt
                        : (workout.modality == ActivityModality.pushUp
                              ? Icons.accessibility_new
                              : (isBike
                                    ? Icons.directions_bike
                                    : Icons.check_circle_outline))),
              color: AppColors.primaryContainer,
              size: 72,
            ),
            const SizedBox(height: 12),
            Text(
              isBike ? 'ATIVIDADE CONCLUÍDA' : 'TREINO CONCLUÍDO',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                fontFamily: 'Anybody',
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatDate(workout.date),
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              workout.title.toUpperCase(),
              style: const TextStyle(
                fontFamily: 'Anybody',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryContainer,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: AppColors.primaryContainer.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.bolt,
                    color: AppColors.primaryContainer,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '+$xpEarned XP GANHOS!',
                    style: const TextStyle(
                      color: AppColors.primaryContainer,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Anybody',
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Map Section
            Container(
              height: 230,
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.2),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildMapSection(hasPath, workout),
            ),
            const SizedBox(height: 24),

            // Strava Grid Stats
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.5,
                children: [
                  if (workout.completedManually)
                    _buildStravaCard('REGISTRO', 'Manual', 'sem medição')
                  else if (isGym)
                    _buildStravaCard(
                      'SÉRIES CONCLUÍDAS',
                      '${workout.intervalsCompleted ?? 0} / ${workout.totalIntervals ?? 0}',
                      'séries',
                    )
                  else
                    _buildStravaCard(
                      'DISTÂNCIA',
                      distanceVal.toStringAsFixed(2),
                      'km',
                    ),
                  _buildStravaCard(
                    speedOrPaceLabel,
                    speedOrPaceValue,
                    speedOrPaceUnit,
                  ),
                  _buildStravaCard('TEMPO DE ATIVIDADE', durationStr, ''),
                  _buildStravaCard(
                    'CALORIAS ESTIMADAS',
                    workout.completedManually ? '--' : caloriesStr,
                    workout.completedManually ? '' : 'kcal',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            WorkoutSplitsTable(workout: workout),
            WorkoutPaceChart(workout: workout),
            WorkoutPaceZonesCard(workout: workout),

            const SizedBox(height: 32),

            // Back button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: AppColors.onPrimaryFixed,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'CONCLUIR',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildMapSection(bool hasPath, Workout workout) {
    if (workout.completedManually ||
        workout.modality == ActivityModality.treadmill) {
      final manual = workout.completedManually;
      return Container(
        color: AppColors.surfaceContainer,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              manual ? Icons.check_circle_outline : Icons.speed,
              color: AppColors.primaryContainer,
              size: 56,
            ),
            const SizedBox(height: 12),
            Text(
              manual ? 'SESSÃO CONCLUÍDA MANUALMENTE' : 'TREINO NA ESTEIRA',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              manual
                  ? 'Realizada fora do acompanhamento do aplicativo. Sem métricas medidas.'
                  : 'Atividade interna, sem rastreamento por GPS.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }
    if (workout.modality == ActivityModality.gym) {
      final details = workout.gymExerciseDetails;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.2),
          ),
        ),
        child: details != null && details.isNotEmpty
            ? ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: details.length,
                separatorBuilder: (_, _) =>
                    const Divider(color: AppColors.outlineVariant, height: 1),
                itemBuilder: (_, idx) {
                  final d = details[idx];
                  final name = d['name'] as String? ?? '';
                  final completedSets = d['completedSetsCount'] as int? ?? 0;
                  final totalSets = d['totalSets'] as int? ?? 0;
                  final repsList =
                      (d['repsPerSet'] as List?)?.cast<int>() ?? <int>[];
                  final weightsList =
                      (d['weights'] as List?)?.cast<double>() ?? <double>[];
                  final hasWeight = weightsList.any((w) => w > 0);

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withValues(
                              alpha: 0.2,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${idx + 1}',
                            style: const TextStyle(
                              color: AppColors.primaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$completedSets/$totalSets séries',
                                style: TextStyle(
                                  color: completedSets == totalSets
                                      ? AppColors.primaryContainer
                                      : AppColors.onSurfaceVariant,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (repsList.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  hasWeight
                                      ? repsList
                                            .asMap()
                                            .entries
                                            .map(
                                              (e) =>
                                                  '${e.value} reps${weightsList[e.key] > 0 ? ' x ${weightsList[e.key].toStringAsFixed(0)}kg' : ''}',
                                            )
                                            .join(' | ')
                                      : repsList
                                            .map((r) => '$r reps')
                                            .join(' | '),
                                  style: TextStyle(
                                    color: AppColors.onSurfaceVariant
                                        .withValues(alpha: 0.7),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              )
            : const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.fitness_center,
                    color: AppColors.primaryContainer,
                    size: 48,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'TREINO DE ACADEMIA',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Anybody',
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Sessão de musculação / fortalecimento.',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
      );
    }
    if (workout.modality == ActivityModality.stationaryBike) {
      return Container(
        color: AppColors.surfaceContainer,
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.directions_bike,
              color: AppColors.primaryContainer,
              size: 64,
            ),
            SizedBox(height: 12),
            Text(
              'ATIVIDADE INDOOR ESTÁTICA',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                fontFamily: 'Anybody',
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Treino de bicicleta ergométrica (sem dados de GPS).',
              style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      );
    }
    if (workout.modality == ActivityModality.plank) {
      return Container(
        color: AppColors.surfaceContainer,
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.fitness_center,
              color: AppColors.primaryContainer,
              size: 64,
            ),
            SizedBox(height: 12),
            Text(
              'ATIVIDADE INDOOR ESTÁTICA',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                fontFamily: 'Anybody',
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Treino de prancha (sem dados de GPS).',
              style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      );
    }
    if (workout.modality == ActivityModality.jumpRope) {
      return Container(
        color: AppColors.surfaceContainer,
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bolt, color: AppColors.primaryContainer, size: 64),
            SizedBox(height: 12),
            Text(
              'ATIVIDADE INDOOR ESTÁTICA',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                fontFamily: 'Anybody',
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Treino de pular corda (sem dados de GPS).',
              style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      );
    }
    if (workout.modality == ActivityModality.pushUp) {
      return Container(
        color: AppColors.surfaceContainer,
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.accessibility_new,
              color: AppColors.primaryContainer,
              size: 64,
            ),
            SizedBox(height: 12),
            Text(
              'ATIVIDADE INDOOR ESTÁTICA',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                fontFamily: 'Anybody',
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Treino de flexão (sem dados de GPS).',
              style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      );
    }
    if (hasPath) {
      return _ReplayableWorkoutMap(workout: workout);
    }
    return Container(
      color: AppColors.surfaceContainer,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.map_outlined, color: AppColors.outlineVariant, size: 48),
          SizedBox(height: 12),
          Text(
            'Sem dados de GPS para este treino.',
            style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildStravaCard(String label, String value, String unit) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                if (unit.isNotEmpty)
                  TextSpan(
                    text: ' $unit',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReplayableWorkoutMap extends StatefulWidget {
  final Workout workout;
  const _ReplayableWorkoutMap({required this.workout});

  @override
  State<_ReplayableWorkoutMap> createState() => _ReplayableWorkoutMapState();
}

class _ReplayableWorkoutMapState extends State<_ReplayableWorkoutMap> {
  bool _isReplaying = false;
  int _replayIndex = 0;
  Timer? _replayTimer;
  List<LatLng> _pathPoints = [];

  @override
  void initState() {
    super.initState();
    _pathPoints = widget.workout.path
        .map((p) => LatLng(p['lat']!, p['lng']!))
        .toList();
    _replayIndex = _pathPoints.length; // Default to full path
  }

  @override
  void dispose() {
    _replayTimer?.cancel();
    super.dispose();
  }

  void _startReplay() {
    _replayTimer?.cancel();
    setState(() {
      _isReplaying = true;
      _replayIndex = 0;
    });

    final totalPoints = _pathPoints.length;
    if (totalPoints == 0) return;

    final int intervalMs = (4000 / totalPoints).clamp(16.0, 150.0).round();

    _replayTimer = Timer.periodic(Duration(milliseconds: intervalMs), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_replayIndex < totalPoints) {
          _replayIndex++;
        } else {
          _isReplaying = false;
          timer.cancel();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_pathPoints.isEmpty) {
      return Container(
        color: AppColors.surfaceContainer,
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.map_outlined, color: AppColors.outlineVariant, size: 48),
            SizedBox(height: 12),
            Text(
              'Sem dados de GPS para este treino.',
              style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13),
            ),
          ],
        ),
      );
    }

    final visiblePoints = _pathPoints.sublist(0, _replayIndex);

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: _pathPoints.first,
            initialZoom: 15,
          ),
          children: [
            TileLayer(
              urlTemplate:
                  'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
              subdomains: const ['a', 'b', 'c', 'd'],
              userAgentPackageName: 'com.example.keepuntildown',
            ),
            PolylineLayer(
              polylines: [
                Polyline(
                  points: visiblePoints,
                  strokeWidth: 5.5,
                  color: const Color(0xFFFC5200),
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                // Start marker
                Marker(
                  point: _pathPoints.first,
                  width: 14,
                  height: 14,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
                // End marker
                if (_replayIndex == _pathPoints.length)
                  Marker(
                    point: _pathPoints.last,
                    width: 14,
                    height: 14,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                // Current runner marker
                if (_isReplaying &&
                    _replayIndex > 0 &&
                    _replayIndex < _pathPoints.length)
                  Marker(
                    point: _pathPoints[_replayIndex - 1],
                    width: 24,
                    height: 24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryContainer.withValues(
                              alpha: 0.5,
                            ),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.directions_run,
                        color: AppColors.onPrimaryFixed,
                        size: 14,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),

        // Replay Button
        Positioned(
          right: 12,
          bottom: 12,
          child: Material(
            color: Colors.black.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(30),
            child: InkWell(
              onTap: () {
                if (_isReplaying) {
                  _replayTimer?.cancel();
                  setState(() {
                    _isReplaying = false;
                    _replayIndex = _pathPoints.length;
                  });
                } else {
                  _startReplay();
                }
              },
              borderRadius: BorderRadius.circular(30),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isReplaying ? Icons.stop : Icons.play_arrow,
                      color: AppColors.primaryContainer,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isReplaying ? 'PARAR' : 'REPLAY',
                      style: const TextStyle(
                        color: AppColors.primaryContainer,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Anybody',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
