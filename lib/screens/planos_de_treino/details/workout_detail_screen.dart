import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../theme/app_theme.dart';
import '../../../models/workout.dart';
import '../../../models/activity_modality.dart';
import '../../../widgets/workout_stats_views.dart';
import '../../../repositories/profile_repository.dart';

class WorkoutDetailScreen extends StatelessWidget {
  final Workout workout;

  const WorkoutDetailScreen({super.key, required this.workout});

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

  @override
  Widget build(BuildContext context) {
    final xpEarned = ProfileRepository.calculateWorkoutXP(workout);
    final hasPath = workout.path.isNotEmpty;
    final distanceVal = workout.distance ?? 0.0;
    final isBike = workout.modality == ActivityModality.stationaryBike;
    final isPlank = workout.modality == ActivityModality.plank;
    final isJumpRope = workout.modality == ActivityModality.jumpRope;
    final isPushUp = workout.modality == ActivityModality.pushUp;
    final isGym = workout.modality == ActivityModality.gym;
    final paceStr = _calculateAveragePace(
      workout.distance,
      workout.totalSeconds,
    );
    final caloriesStr = _calculateCalories(workout);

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

    // Duration format H:M:S or M:S
    final hours = workout.totalSeconds ~/ 3600;
    final minutes = (workout.totalSeconds % 3600) ~/ 60;
    final seconds = workout.totalSeconds % 60;
    final durationStr = workout.completedManually
        ? '--'
        : hours > 0
        ? '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}'
        : '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: const Text(
          'DETALHES DA ATIVIDADE',
          style: TextStyle(
            fontFamily: 'Anybody',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Info
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workout.title.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Anybody',
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDate(workout.date),
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer.withValues(
                            alpha: 0.1,
                          ),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: AppColors.primaryContainer.withValues(
                              alpha: 0.3,
                            ),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.bolt,
                              color: AppColors.primaryContainer,
                              size: 14,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '+$xpEarned XP',
                              style: const TextStyle(
                                color: AppColors.primaryContainer,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Anybody',
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Map Section
            Container(
              height: 250,
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.2),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildMapSection(
                hasPath,
                isBike,
                isPlank,
                isJumpRope,
                isPushUp,
                workout,
              ),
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
            const SizedBox(height: 24),

            // Optional intervals detail card
            if (workout.totalIntervals != null &&
                workout.totalIntervals! > 0) ...[
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.outlineVariant.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      color: AppColors.primaryContainer,
                      size: 28,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TREINO INTERVALADO',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Concluiu ${workout.intervalsCompleted} de ${workout.totalIntervals} intervalos planejados.',
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            WorkoutSplitsTable(workout: workout),
            WorkoutPaceChart(workout: workout),
            WorkoutPaceZonesCard(workout: workout),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildMapSection(
    bool hasPath,
    bool isBike,
    bool isPlank,
    bool isJumpRope,
    bool isPushUp,
    Workout workout,
  ) {
    if (workout.completedManually) {
      return Container(
        color: AppColors.surfaceContainer,
        padding: const EdgeInsets.all(16),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline,
              color: AppColors.primaryContainer,
              size: 56,
            ),
            SizedBox(height: 12),
            Text(
              'SESSÃO CONCLUÍDA MANUALMENTE',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Realizada fora do acompanhamento do aplicativo. Sem métricas medidas.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
      );
    }
    if (workout.modality == ActivityModality.treadmill) {
      return Container(
        color: AppColors.surfaceContainer,
        padding: const EdgeInsets.all(16),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.speed, color: AppColors.primaryContainer, size: 56),
            SizedBox(height: 12),
            Text(
              'TREINO NA ESTEIRA',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Atividade interna, sem rastreamento por GPS.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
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
    if (isBike) {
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
    if (isPlank) {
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
    if (isJumpRope) {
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
    if (isPushUp) {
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
      return FlutterMap(
        options: MapOptions(
          initialCenter: LatLng(
            workout.path.first['lat']!,
            workout.path.first['lng']!,
          ),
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
                points: workout.path
                    .map((p) => LatLng(p['lat']!, p['lng']!))
                    .toList(),
                strokeWidth: 5.5,
                color: const Color(0xFFFC5200),
              ),
            ],
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(
                  workout.path.first['lat']!,
                  workout.path.first['lng']!,
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Marker(
                point: LatLng(
                  workout.path.last['lat']!,
                  workout.path.last['lng']!,
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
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
