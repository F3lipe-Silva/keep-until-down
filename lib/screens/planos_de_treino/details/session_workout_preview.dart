import 'package:flutter/material.dart';

import '../../../models/activity_modality.dart';
import '../../../models/training_plan.dart';
import '../../../models/workout_interval.dart';
import '../../../theme/app_theme.dart';

/// A read-only preview of the actual session steps, available before starting.
/// Consecutive identical work/recovery pairs are condensed into a repeat block
/// so the plan remains readable on a narrow phone screen.
class SessionWorkoutPreview extends StatelessWidget {
  final WorkoutSession session;

  const SessionWorkoutPreview({super.key, required this.session});

  static String _decimal(double value, [int places = 1]) =>
      value.toStringAsFixed(places).replaceAll('.', ',');

  static String _duration(int seconds) {
    if (seconds < 60) return '$seconds s';
    final minutes = seconds ~/ 60;
    final remainder = seconds % 60;
    return remainder == 0 ? '$minutes min' : '$minutes min $remainder s';
  }

  static bool _same(WorkoutInterval a, WorkoutInterval b) =>
      a.type == b.type &&
      a.durationSeconds == b.durationSeconds &&
      a.distanceKm == b.distanceKm &&
      a.repetitions == b.repetitions &&
      a.targetSpeedKph == b.targetSpeedKph &&
      a.targetInclinePercent == b.targetInclinePercent &&
      a.cue == b.cue;

  static List<_PreviewBlock> _blocks(List<WorkoutInterval> intervals) {
    if (intervals.isEmpty) return [];
    final blocks = <_PreviewBlock>[];
    final firstIsWarmup = intervals.first.type == ActivityType.walk;
    final lastIsCooldown =
        intervals.length > 1 && intervals.last.type == ActivityType.walk;
    final start = firstIsWarmup ? 1 : 0;
    final end = lastIsCooldown ? intervals.length - 1 : intervals.length;

    if (firstIsWarmup) {
      blocks.add(_PreviewBlock([intervals.first], label: 'Aquecimento'));
    }

    var index = start;
    while (index < end) {
      if (index + 3 < end &&
          intervals[index].type != intervals[index + 1].type &&
          _same(intervals[index], intervals[index + 2]) &&
          _same(intervals[index + 1], intervals[index + 3])) {
        var repetitions = 2;
        while (index + repetitions * 2 + 1 < end &&
            _same(intervals[index], intervals[index + repetitions * 2]) &&
            _same(
              intervals[index + 1],
              intervals[index + repetitions * 2 + 1],
            )) {
          repetitions++;
        }
        blocks.add(
          _PreviewBlock([
            intervals[index],
            intervals[index + 1],
          ], repeats: repetitions),
        );
        index += repetitions * 2;
      } else {
        blocks.add(_PreviewBlock([intervals[index]]));
        index++;
      }
    }

    if (lastIsCooldown) {
      blocks.add(_PreviewBlock([intervals.last], label: 'Desaquecimento'));
    }
    return blocks;
  }

  String _activityName(WorkoutInterval interval) {
    if (interval.type == ActivityType.walk) {
      return switch (session.modality) {
        ActivityModality.plank ||
        ActivityModality.jumpRope ||
        ActivityModality.pushUp => 'Descanso',
        ActivityModality.stationaryBike => 'Pedalada leve',
        _ => 'Recuperação / caminhada',
      };
    }
    return switch (session.modality) {
      ActivityModality.stationaryBike => 'Pedalada forte',
      ActivityModality.plank => 'Prancha',
      ActivityModality.jumpRope => 'Pular corda',
      ActivityModality.pushUp => 'Flexões',
      ActivityModality.walk => 'Caminhada rápida',
      _ => 'Corrida',
    };
  }

  String _mainValue(WorkoutInterval interval) {
    if (interval.repetitions != null) {
      return '${interval.repetitions} repetições';
    }
    if (interval.distanceKm != null) {
      return '${_decimal(interval.distanceKm!)} km';
    }
    return _duration(interval.durationSeconds ?? 0);
  }

  String _sessionTime() {
    final intervals = session.intervals;
    final timedSeconds = intervals.fold<int>(
      0,
      (sum, interval) => sum + (interval.durationSeconds ?? 0),
    );
    final distances = intervals
        .where((interval) => interval.distanceKm != null)
        .toList();
    final unknownDistance = distances.any(
      (interval) =>
          interval.targetSpeedKph == null || interval.targetSpeedKph! <= 0,
    );
    final estimatedDistanceSeconds = distances.fold<int>(
      0,
      (sum, interval) => sum + interval.plannedDurationSeconds,
    );
    final includesRepetitions = intervals.any(
      (interval) => interval.repetitions != null,
    );

    if (unknownDistance) {
      final totalDistance = distances.fold<double>(
        0,
        (sum, interval) => sum + interval.distanceKm!,
      );
      return '${timedSeconds > 0 ? '${_duration(timedSeconds)} + ' : ''}${_decimal(totalDistance)} km';
    }
    if (includesRepetitions) {
      return '${timedSeconds > 0 ? '${_duration(timedSeconds)} + ' : ''}séries';
    }
    return '${estimatedDistanceSeconds > 0 ? '≈ ' : ''}${_duration(timedSeconds + estimatedDistanceSeconds)}';
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _blocks(session.intervals);
    final isTreadmill = session.modality == ActivityModality.treadmill;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.schedule,
                color: AppColors.primaryContainer,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DURAÇÃO / META',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _sessionTime(),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${session.intervals.length} etapas',
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'COMO SERÁ O TREINO',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          isTreadmill
              ? 'Ajuste a velocidade e a inclinação no painel da esteira em cada etapa.'
              : 'Siga esta sequência antes de encerrar a atividade.',
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        if (blocks.isEmpty)
          const Text('Este treino ainda não tem etapas definidas.')
        else
          for (var i = 0; i < blocks.length; i++) ...[
            _buildBlock(blocks[i], i + 1),
            if (i < blocks.length - 1) const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _buildBlock(_PreviewBlock block, int step) {
    return Container(
      key: ValueKey('preview-block-$step'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: block.repeats > 1
              ? AppColors.primaryContainer.withValues(alpha: 0.4)
              : AppColors.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (block.repeats > 1) ...[
            Text(
              'BLOCO $step • REPETIR ${block.repeats} VEZES',
              style: const TextStyle(
                color: AppColors.primaryContainer,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
          ],
          for (var i = 0; i < block.intervals.length; i++) ...[
            _buildInterval(
              block.intervals[i],
              label: block.label,
              step: block.repeats == 1 ? step : null,
            ),
            if (i < block.intervals.length - 1) ...[
              const SizedBox(height: 8),
              Divider(
                height: 1,
                color: AppColors.outlineVariant.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildInterval(WorkoutInterval interval, {String? label, int? step}) {
    final accent = interval.type == ActivityType.run;
    final speed = interval.targetSpeedKph;
    final incline = interval.targetInclinePercent;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: step != null
              ? Text(
                  '$step',
                  style: const TextStyle(
                    color: AppColors.primaryContainer,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                )
              : Icon(
                  accent ? Icons.directions_run : Icons.more_time,
                  color: AppColors.primaryContainer,
                  size: 18,
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label ?? _activityName(interval),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _mainValue(interval),
                style: const TextStyle(
                  color: AppColors.primaryContainer,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (speed != null || incline != null) ...[
                const SizedBox(height: 4),
                Text(
                  [
                    if (speed != null) 'Velocidade ${_decimal(speed)} km/h',
                    if (incline != null) 'Inclinação ${_decimal(incline)}%',
                  ].join(' • '),
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 12,
                  ),
                ),
              ],
              if (interval.cue != null && interval.cue!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  interval.cue!,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PreviewBlock {
  final List<WorkoutInterval> intervals;
  final int repeats;
  final String? label;

  const _PreviewBlock(this.intervals, {this.repeats = 1, this.label});
}
