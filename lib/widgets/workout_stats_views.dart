import 'package:flutter/material.dart';
import '../models/workout.dart';
import '../theme/app_theme.dart';

class WorkoutPaceChart extends StatelessWidget {
  final Workout workout;

  const WorkoutPaceChart({super.key, required this.workout});

  @override
  Widget build(BuildContext context) {
    final splits = workout.splits;
    if (splits.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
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
        children: [
          const Text(
            'ANÁLISE DE RITMO',
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(painter: PaceChartPainter(splits: splits)),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Distância (km)',
              style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class PaceChartPainter extends CustomPainter {
  final List<double> splits;

  PaceChartPainter({required this.splits});

  @override
  void paint(Canvas canvas, Size size) {
    if (splits.isEmpty) return;

    final double paddingLeft = 35.0;
    final double paddingRight = 15.0;
    final double paddingTop = 25.0;
    final double paddingBottom = 15.0;

    final double chartWidth = size.width - paddingLeft - paddingRight;
    final double chartHeight = size.height - paddingTop - paddingBottom;

    // Find min and max
    double maxPace = splits.reduce((a, b) => a > b ? a : b);
    double minPace = splits.reduce((a, b) => a < b ? a : b);

    // Padding for pace range
    double range = maxPace - minPace;
    if (range < 10) {
      maxPace += 15.0;
      minPace -= 15.0;
    } else {
      maxPace += range * 0.2;
      minPace -= range * 0.2;
    }
    if (minPace < 0) minPace = 0;

    // Draw horizontal grid lines and pace labels
    final Paint gridPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.15)
      ..strokeWidth = 1.0;

    final int gridLinesCount = 3;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (int i = 0; i <= gridLinesCount; i++) {
      final double ratio = i / gridLinesCount;
      final double y = paddingTop + ratio * chartHeight;
      // Grid line
      canvas.drawLine(
        Offset(paddingLeft, y),
        Offset(size.width - paddingRight, y),
        gridPaint,
      );

      // Pace value at this grid line
      final double paceAtLine = minPace + ratio * (maxPace - minPace);
      final minutes = paceAtLine ~/ 60;
      final seconds = (paceAtLine % 60).round();
      final String label = "$minutes:${seconds.toString().padLeft(2, '0')}";

      textPainter.text = TextSpan(
        text: label,
        style: TextStyle(
          color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
          fontSize: 8,
          fontFamily: 'JetBrains Mono',
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(paddingLeft - textPainter.width - 6, y - textPainter.height / 2),
      );
    }

    // Map points
    final List<Offset> points = [];
    if (splits.length == 1) {
      final double x = paddingLeft + chartWidth / 2;
      final double ratio = (splits[0] - minPace) / (maxPace - minPace);
      final double y = paddingTop + ratio * chartHeight;
      points.add(Offset(x, y));
    } else {
      for (int i = 0; i < splits.length; i++) {
        final double x = paddingLeft + (i / (splits.length - 1)) * chartWidth;
        final double ratio = (splits[i] - minPace) / (maxPace - minPace);
        final double y = paddingTop + ratio * chartHeight;
        points.add(Offset(x, y));
      }
    }

    // Draw area under the curve
    if (points.isNotEmpty) {
      final Path areaPath = Path();
      areaPath.moveTo(points.first.dx, paddingTop + chartHeight);
      for (final p in points) {
        areaPath.lineTo(p.dx, p.dy);
      }
      areaPath.lineTo(points.last.dx, paddingTop + chartHeight);
      areaPath.close();

      final Paint areaPaint = Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFFFC5200).withValues(alpha: 0.35),
                const Color(0xFFFC5200).withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromLTRB(
                paddingLeft,
                paddingTop,
                size.width - paddingRight,
                paddingTop + chartHeight,
              ),
            );

      canvas.drawPath(areaPath, areaPaint);
    }

    // Draw the path line
    if (points.length > 1) {
      final Path linePath = Path();
      linePath.moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }

      final Paint linePaint = Paint()
        ..color =
            const Color(0xFFFC5200) // Strava Orange
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(linePath, linePaint);
    }

    // Draw points & labels
    final Paint pointPaint = Paint()
      ..color = AppColors
          .primaryContainer // Volt Accent
      ..strokeWidth = 2.0;

    final Paint pointOutlinePaint = Paint()
      ..color = AppColors.background
      ..style = PaintingStyle.fill;

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      // Draw outer circle, then inner circle
      canvas.drawCircle(p, 5.0, Paint()..color = const Color(0xFFFC5200));
      canvas.drawCircle(p, 3.5, pointOutlinePaint);
      canvas.drawCircle(p, 2.0, pointPaint);

      // Label above the point
      final double pace = splits[i];
      final minutes = pace ~/ 60;
      final seconds = (pace % 60).round();
      final String label = "$minutes'${seconds.toString().padLeft(2, '0')}\"";

      textPainter.text = TextSpan(
        text: label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8,
          fontWeight: FontWeight.bold,
          fontFamily: 'JetBrains Mono',
        ),
      );
      textPainter.layout();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            p.dx - textPainter.width / 2 - 3,
            p.dy - textPainter.height - 8,
            textPainter.width + 6,
            textPainter.height + 2,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = AppColors.surfaceContainerHigh.withValues(alpha: 0.95),
      );
      textPainter.paint(
        canvas,
        Offset(p.dx - textPainter.width / 2, p.dy - textPainter.height - 7),
      );

      // X-axis label (KM number)
      final String kmLabel = "${i + 1}";
      textPainter.text = TextSpan(
        text: kmLabel,
        style: TextStyle(
          color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
          fontSize: 8,
          fontFamily: 'JetBrains Mono',
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(p.dx - textPainter.width / 2, paddingTop + chartHeight + 4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class WorkoutSplitsTable extends StatelessWidget {
  final Workout workout;

  const WorkoutSplitsTable({super.key, required this.workout});

  String _formatPace(double paceDecimal) {
    if (paceDecimal.isInfinite || paceDecimal.isNaN || paceDecimal < 0.1) {
      return '--:--';
    }
    final minutes = paceDecimal ~/ 60;
    final seconds = (paceDecimal % 60).round();
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatDuration(double durationSeconds) {
    final totalSecs = durationSeconds.round();
    final minutes = totalSecs ~/ 60;
    final seconds = totalSecs % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final splits = workout.splits;
    if (splits.isEmpty) {
      return const SizedBox.shrink();
    }

    // Find fastest split to show custom UI highlight
    double fastestPace = splits.reduce((a, b) => a < b ? a : b);

    // Total distance
    double totalDist = workout.distance ?? 0.0;
    List<double> splitDistances = [];
    for (int i = 0; i < splits.length; i++) {
      if (i == splits.length - 1) {
        double completedDist = i.toDouble();
        double lastDist = totalDist - completedDist;
        splitDistances.add(lastDist > 0.05 ? lastDist : 1.0);
      } else {
        splitDistances.add(1.0);
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
        children: [
          const Text(
            'PARCIAIS (SPLITS)',
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          // Table Header
          const Row(
            children: [
              SizedBox(
                width: 40,
                child: Text(
                  'KM',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'PACE RITMO',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              SizedBox(
                width: 80,
                child: Text(
                  'TEMPO',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          const Divider(
            color: AppColors.outlineVariant,
            height: 20,
            thickness: 0.5,
          ),
          // List of splits
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: splits.length,
            separatorBuilder: (context, index) => const Divider(
              color: AppColors.outlineVariant,
              height: 16,
              thickness: 0.2,
            ),
            itemBuilder: (context, index) {
              final pace = splits[index];
              final dist = splitDistances[index];
              final duration = pace * dist;
              final isFastest = pace == fastestPace;

              return Row(
                children: [
                  // KM Number
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 14,
                        fontWeight: isFastest
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isFastest
                            ? AppColors.primaryContainer
                            : AppColors.onSurface,
                      ),
                    ),
                  ),
                  // Pace and horizontal bar representation
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${_formatPace(pace)} /km',
                              style: TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 14,
                                fontWeight: isFastest
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isFastest
                                    ? AppColors.primaryContainer
                                    : AppColors.onSurface,
                              ),
                            ),
                            if (dist < 0.99) ...[
                              const SizedBox(width: 6),
                              Text(
                                '(${dist.toStringAsFixed(2)} km)',
                                style: const TextStyle(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            if (isFastest) ...[
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.flash_on,
                                color: AppColors.primaryContainer,
                                size: 14,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Split duration
                  SizedBox(
                    width: 80,
                    child: Text(
                      _formatDuration(duration),
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 14,
                        fontWeight: isFastest
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isFastest
                            ? AppColors.primaryContainer
                            : AppColors.onSurface,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class WorkoutPaceZonesCard extends StatelessWidget {
  final Workout workout;

  const WorkoutPaceZonesCard({super.key, required this.workout});

  @override
  Widget build(BuildContext context) {
    final splits = workout.splits;
    if (splits.isEmpty) {
      return const SizedBox.shrink();
    }

    // Time spent in each zone (seconds)
    double timeZ1 = 0; // > 6:30
    double timeZ2 = 0; // 5:30 - 6:30
    double timeZ3 = 0; // 4:30 - 5:30
    double timeZ4 = 0; // 3:45 - 4:30
    double timeZ5 = 0; // < 3:45

    // Total distance
    double totalDist = workout.distance ?? 0.0;

    // We calculate durations for each split
    for (int i = 0; i < splits.length; i++) {
      final pace = splits[i]; // seconds per km
      double dist = 1.0;
      if (i == splits.length - 1) {
        double completedDist = i.toDouble();
        double lastDist = totalDist - completedDist;
        dist = lastDist > 0.05 ? lastDist : 1.0;
      }

      final duration = pace * dist; // seconds spent in this split

      // Classify pace (seconds per km)
      // 3:45 min/km = 225 seconds/km
      // 4:30 min/km = 270 seconds/km
      // 5:30 min/km = 330 seconds/km
      // 6:30 min/km = 390 seconds/km
      if (pace < 225) {
        timeZ5 += duration;
      } else if (pace >= 225 && pace < 270) {
        timeZ4 += duration;
      } else if (pace >= 270 && pace < 330) {
        timeZ3 += duration;
      } else if (pace >= 330 && pace < 390) {
        timeZ2 += duration;
      } else {
        timeZ1 += duration;
      }
    }

    final totalZoneTime = timeZ1 + timeZ2 + timeZ3 + timeZ4 + timeZ5;
    if (totalZoneTime == 0) return const SizedBox.shrink();

    String formatDuration(double durationSeconds) {
      final totalSecs = durationSeconds.round();
      final minutes = totalSecs ~/ 60;
      final seconds = totalSecs % 60;
      return '$minutes:${seconds.toString().padLeft(2, '0')}';
    }

    Widget buildZoneRow(
      String title,
      String paceRange,
      double time,
      double percent,
      Color color,
    ) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${formatDuration(time)} (${(percent * 100).toStringAsFixed(0)}%)',
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                    fontFamily: 'JetBrains Mono',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              paceRange,
              style: TextStyle(
                color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percent,
                minHeight: 6,
                backgroundColor: AppColors.outlineVariant.withValues(
                  alpha: 0.15,
                ),
                color: color,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
        children: [
          const Text(
            'DISTRIBUIÇÃO DE RITMO (ESFORÇO)',
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          buildZoneRow(
            'Z5 Anaeróbica (Máximo)',
            '< 3:45 /km',
            timeZ5,
            timeZ5 / totalZoneTime,
            Colors.redAccent,
          ),
          buildZoneRow(
            'Z4 Limiar (Difícil)',
            '3:45 - 4:30 /km',
            timeZ4,
            timeZ4 / totalZoneTime,
            Colors.orangeAccent,
          ),
          buildZoneRow(
            'Z3 Ritmo (Moderado)',
            '4:30 - 5:30 /km',
            timeZ3,
            timeZ3 / totalZoneTime,
            AppColors.primaryContainer,
          ),
          buildZoneRow(
            'Z2 Aeróbica (Leve)',
            '5:30 - 6:30 /km',
            timeZ2,
            timeZ2 / totalZoneTime,
            Colors.greenAccent,
          ),
          buildZoneRow(
            'Z1 Recuperação (Muito Leve)',
            '> 6:30 /km',
            timeZ1,
            timeZ1 / totalZoneTime,
            Colors.blueAccent,
          ),
        ],
      ),
    );
  }
}
