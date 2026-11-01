import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../models/gym_workout.dart';
import '../../../theme/app_theme.dart';

/// Premium Exercise Visual Component with support for:
/// 1. Local image file
/// 2. Remote network image (cached for offline re-use)
/// 3. Rich, dynamic procedural vector illustration themed by muscle group & equipment
///    guaranteeing that 100% of exercises have stunning, modern visuals even completely offline.
class ExerciseMedia extends StatelessWidget {
  final GymExercise exercise;
  final double height;
  final double? width;
  final BorderRadius borderRadius;
  final bool animate;
  final bool showBadge;
  final BoxFit fit;

  const ExerciseMedia({
    super.key,
    required this.exercise,
    this.height = 210,
    this.width,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.animate = true,
    this.showBadge = true,
    this.fit = BoxFit.cover,
  });

  static (Color, Color) _muscleGroupGradient(String group) {
    final lower = group.toLowerCase();
    if (lower.contains('peito')) {
      return (const Color(0xFFEF4444), const Color(0xFF7F1D1D));
    } else if (lower.contains('costas')) {
      return (const Color(0xFF3B82F6), const Color(0xFF1E3A8A));
    } else if (lower.contains('perna') ||
        lower.contains('quadríceps') ||
        lower.contains('panturrilha') ||
        lower.contains('glúteo')) {
      return (const Color(0xFF10B981), const Color(0xFF064E3B));
    } else if (lower.contains('ombro')) {
      return (const Color(0xFFF59E0B), const Color(0xFF78350F));
    } else if (lower.contains('bíceps') ||
        lower.contains('tríceps') ||
        lower.contains('braço') ||
        lower.contains('antebraço')) {
      return (const Color(0xFF8B5CF6), const Color(0xFF4C1D95));
    } else if (lower.contains('abdômen') || lower.contains('core')) {
      return (const Color(0xFF06B6D4), const Color(0xFF164E63));
    }
    return (const Color(0xFF6366F1), const Color(0xFF312E81));
  }

  static IconData _equipmentIcon(String equipment) {
    final lower = equipment.toLowerCase();
    if (lower.contains('halter')) {
      return Icons.fitness_center;
    } else if (lower.contains('barra')) {
      return Icons.horizontal_rule_rounded;
    } else if (lower.contains('polia') || lower.contains('cabo')) {
      return Icons.cable;
    } else if (lower.contains('máquina')) {
      return Icons.precision_manufacturing_outlined;
    } else if (lower.contains('peso do corpo') || lower.contains('nenhum')) {
      return Icons.accessibility_new_rounded;
    }
    return Icons.fitness_center;
  }

  Widget _buildProceduralIllustration(BuildContext context) {
    final (primaryColor, darkColor) = _muscleGroupGradient(exercise.muscleGroup);
    final eqIcon = _equipmentIcon(exercise.equipment);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            darkColor.withValues(alpha: 0.95),
            AppColors.surfaceContainerHigh,
            darkColor.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background dynamic muscle flow lines
          CustomPaint(
            painter: _AthleticRhythmPainter(accentColor: primaryColor),
          ),

          // Central thematic equipment badge
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: height < 120 ? 44 : 64,
                  height: height < 120 ? 44 : 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        primaryColor.withValues(alpha: 0.35),
                        primaryColor.withValues(alpha: 0.1),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.25),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    eqIcon,
                    color: primaryColor,
                    size: height < 120 ? 22 : 32,
                  ),
                ),
                if (height >= 140) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.background.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: primaryColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      exercise.equipment.toUpperCase(),
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Top badge with muscle group
          if (showBadge && height >= 100)
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.5),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  exercise.muscleGroup.toUpperCase(),
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),

          // Bottom name bar for tall representations
          if (height >= 160)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.75),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Text(
                  exercise.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Anybody',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = exercise.effectiveImageUrl;

    Widget content;
    if (image != null && image.isNotEmpty) {
      if (image.startsWith('http://') || image.startsWith('https://')) {
        content = CachedNetworkImage(
          imageUrl: image,
          width: width,
          height: height,
          fit: fit,
          placeholder: (ctx, url) => _buildProceduralIllustration(ctx),
          errorWidget: (ctx, url, error) => _buildProceduralIllustration(ctx),
        );
      } else if (image.startsWith('assets/')) {
        content = Image.asset(
          image,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (ctx, error, stackTrace) =>
              _buildProceduralIllustration(ctx),
        );
      } else {
        final file = File(image);
        if (file.existsSync()) {
          content = Image.file(
            file,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (ctx, error, stackTrace) =>
                _buildProceduralIllustration(ctx),
          );
        } else {
          content = _buildProceduralIllustration(context);
        }
      }
    } else {
      content = _buildProceduralIllustration(context);
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: content,
    );
  }
}

/// Custom painter for dynamic sports curves and fiber contours
class _AthleticRhythmPainter extends CustomPainter {
  final Color accentColor;

  _AthleticRhythmPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = accentColor.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Curved wave lines
    final path1 = Path();
    path1.moveTo(0, size.height * 0.3);
    path1.cubicTo(
      size.width * 0.35,
      size.height * 0.1,
      size.width * 0.65,
      size.height * 0.6,
      size.width,
      size.height * 0.4,
    );
    canvas.drawPath(path1, paint);

    final path2 = Path();
    path2.moveTo(0, size.height * 0.7);
    path2.cubicTo(
      size.width * 0.3,
      size.height * 0.9,
      size.width * 0.7,
      size.height * 0.4,
      size.width,
      size.height * 0.8,
    );
    paint.color = accentColor.withValues(alpha: 0.05);
    canvas.drawPath(path2, paint);

    // Subtle corner circle
    final circlePaint = Paint()
      ..color = accentColor.withValues(alpha: 0.04)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.18),
        size.width * 0.3, circlePaint);
  }

  @override
  bool shouldRepaint(covariant _AthleticRhythmPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}
