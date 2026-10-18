import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../models/gym_workout.dart';
import '../../../services/appwrite_service.dart';
import '../../../theme/app_theme.dart';

class ExerciseMediaCatalog {
  ExerciseMediaCatalog._();

  static const String bucketId = 'exercise_images';

  static bool hasMedia(GymExercise exercise) => exercise.id.startsWith('def_');

  static String fileId(GymExercise exercise, int frame) =>
      '${exercise.id}_$frame';

  static String urlFor(GymExercise exercise, int frame) {
    final file = Uri.encodeComponent(fileId(exercise, frame));
    final bucket = Uri.encodeComponent(bucketId);
    final project = Uri.encodeQueryComponent(AppwriteService.projectId);
    return '${AppwriteService.endpoint}/storage/buckets/$bucket/files/$file/view?project=$project';
  }

  static List<String> urlsFor(GymExercise exercise) {
    if (!hasMedia(exercise)) return const [];
    return [urlFor(exercise, 0), urlFor(exercise, 1)];
  }
}

class ExerciseMedia extends StatefulWidget {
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
    this.fit = BoxFit.contain,
  });

  @override
  State<ExerciseMedia> createState() => _ExerciseMediaState();
}

class _ExerciseMediaState extends State<ExerciseMedia> {
  Timer? _timer;
  int _frame = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant ExerciseMedia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id ||
        oldWidget.animate != widget.animate) {
      _frame = 0;
      _timer?.cancel();
      _startTimer();
    }
  }

  void _startTimer() {
    if (!widget.animate || !ExerciseMediaCatalog.hasMedia(widget.exercise)) {
      return;
    }
    _timer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (mounted) setState(() => _frame = _frame == 0 ? 1 : 0);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasMedia = ExerciseMediaCatalog.hasMedia(widget.exercise);
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Container(
        width: widget.width,
        height: widget.height,
        color: AppColors.surfaceContainerHigh,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasMedia)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: CachedNetworkImage(
                  key: ValueKey('${widget.exercise.id}-$_frame'),
                  imageUrl: ExerciseMediaCatalog.urlFor(
                    widget.exercise,
                    _frame,
                  ),
                  cacheKey: ExerciseMediaCatalog.fileId(
                    widget.exercise,
                    _frame,
                  ),
                  fit: widget.fit,
                  fadeInDuration: const Duration(milliseconds: 120),
                  placeholder: (_, _) => _placeholder(),
                  errorWidget: (_, _, _) => _placeholder(showOfflineHint: true),
                ),
              )
            else
              _placeholder(showOfflineHint: false),
            if (hasMedia && widget.showBadge)
              Positioned(
                left: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.animate
                            ? Icons.play_circle_outline
                            : Icons.image_outlined,
                        size: 14,
                        color: AppColors.primaryContainer,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        widget.animate ? 'DEMONSTRAÇÃO' : 'EXERCÍCIO',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder({bool showOfflineHint = false}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              showOfflineHint
                  ? Icons.image_not_supported_outlined
                  : Icons.fitness_center,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
              size: widget.height < 100 ? 24 : 40,
            ),
            if (widget.height >= 110) ...[
              const SizedBox(height: 8),
              Text(
                showOfflineHint
                    ? 'Mídia indisponível neste momento'
                    : widget.exercise.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.onSurfaceVariant.withValues(alpha: 0.75),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
