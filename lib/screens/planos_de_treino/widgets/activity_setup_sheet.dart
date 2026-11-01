import 'package:flutter/material.dart';

import '../../../models/activity_modality.dart';
import '../../../models/stretching_option.dart';
import '../../../models/workout_interval.dart';
import '../../../screens/corrida_ativa/corrida_ativa_screen.dart';
import '../../../screens/corrida_ativa/widgets/stretching_editor.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/value_input_dialog.dart';

/// Bottom sheet used by the "Todos os exercícios" catalog. The user tunes the
/// activity (time/distance and stretching) before starting, so a single tap on
/// a card is enough to reach a sensible configuration.
Future<List<WorkoutInterval>?> showActivitySetupSheet(
  BuildContext context, {
  required String title,
  required String description,
  required String badge,
  required ActivityModality modality,
  required bool isTimeOnly,
  required double defaultMinutes,
}) {
  return showModalBottomSheet<List<WorkoutInterval>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      var distanceMode = false;
      var value = defaultMinutes;
      var stretching = StretchingOption.both;
      final defaultStretchMinutes = (defaultStretchSecondsFor(modality) / 60)
          .round()
          .clamp(1, 60);
      var initialMinutes = defaultStretchMinutes;
      var finalMinutes = defaultStretchMinutes;

      return StatefulBuilder(
        builder: (context, updateSheet) {
          final maxValue = distanceMode ? 42.0 : 120.0;
          final minValue = distanceMode ? 1.0 : 5.0;
          final divisions = distanceMode ? 41 : 23;

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.92,
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  24 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withValues(
                              alpha: 0.15,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            _iconFor(modality),
                            color: AppColors.primaryContainer,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Anybody',
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  badge,
                                  style: const TextStyle(
                                    color: AppColors.primaryContainer,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      description,
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (!isTimeOnly) ...[
                      const _SectionLabel('MODO'),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _ModeOption(
                              label: 'Tempo',
                              icon: Icons.timer_outlined,
                              selected: !distanceMode,
                              onTap: () => updateSheet(() {
                                distanceMode = false;
                                value = defaultMinutes;
                              }),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ModeOption(
                              label: 'Distância',
                              icon: Icons.straighten_rounded,
                              selected: distanceMode,
                              onTap: () => updateSheet(() {
                                distanceMode = true;
                                value = 5;
                              }),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                    ],
                    _SectionLabel(distanceMode ? 'DISTÂNCIA ALVO' : 'DURAÇÃO'),
                    const SizedBox(height: 10),
                    Center(
                      child: InkWell(
                        key: const ValueKey('activity-value-editor'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          final next = await showValueInputDialog(
                            context,
                            title: distanceMode
                                ? 'Distância alvo'
                                : 'Duração da atividade',
                            initialValue: value,
                            isDistance: distanceMode,
                          );
                          if (next == null) return;
                          updateSheet(() => value = next);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  distanceMode
                                      ? '${value.toStringAsFixed(1)} km'
                                      : '${value.toInt()} min',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 44,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'JetBrains Mono',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Slider(
                      value: value.clamp(minValue, maxValue),
                      min: minValue,
                      max: maxValue,
                      divisions: divisions,
                      activeColor: AppColors.primaryContainer,
                      inactiveColor: AppColors.surfaceContainer,
                      label: distanceMode
                          ? '${value.toStringAsFixed(0)} km'
                          : '${value.toInt()} min',
                      onChanged: (next) => updateSheet(() => value = next),
                    ),
                    if (isTimeOnly) ...[
                      const SizedBox(height: 2),
                      Text(
                        modality == ActivityModality.treadmill
                            ? 'Atividade por tempo, sem GPS. Informe a distância do painel ao concluir.'
                            : modality == ActivityModality.stationaryBike
                            ? 'Atividade por tempo. Informe a distância manualmente ao concluir.'
                            : 'Atividade indoor por tempo, sem necessidade de GPS.',
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    const _SectionLabel('ALONGAMENTO'),
                    const SizedBox(height: 10),
                    StretchingEditor(
                      option: stretching,
                      initialMinutes: initialMinutes,
                      finalMinutes: finalMinutes,
                      onOptionChanged: (option) =>
                          updateSheet(() => stretching = option),
                      onInitialMinutesChanged: (minutes) =>
                          updateSheet(() => initialMinutes = minutes),
                      onFinalMinutesChanged: (minutes) =>
                          updateSheet(() => finalMinutes = minutes),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _summaryText(
                        stretching: stretching,
                        value: value,
                        distanceMode: distanceMode,
                        initialMinutes: initialMinutes,
                        finalMinutes: finalMinutes,
                      ),
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          final interval = distanceMode
                              ? WorkoutInterval(
                                  type: ActivityType.run,
                                  distanceKm: value,
                                )
                              : WorkoutInterval(
                                  type: modality == ActivityModality.walk
                                      ? ActivityType.walk
                                      : ActivityType.run,
                                  durationSeconds: (value * 60).toInt(),
                                );
                          final intervals = applyStretchingOption(
                            [interval],
                            stretching,
                            modality,
                            initialStretchSeconds: initialMinutes * 60,
                            finalStretchSeconds: finalMinutes * 60,
                          );
                          Navigator.pop(sheetContext, intervals);
                        },
                        icon: const Icon(Icons.play_arrow_rounded, size: 22),
                        label: const Text(
                          'INICIAR AGORA',
                          style: TextStyle(
                            fontFamily: 'Anybody',
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.onPrimaryFixed,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

String _summaryText({
  required StretchingOption stretching,
  required double value,
  required bool distanceMode,
  required int initialMinutes,
  required int finalMinutes,
}) {
  if (stretching == StretchingOption.none) {
    return distanceMode
        ? 'Sem alongamento. O tempo será contado durante a atividade.'
        : 'Sem alongamento. Duração total de ${value.toInt()} min.';
  }

  final initial = stretching.includesInitial ? initialMinutes : 0;
  final finalStretch = stretching.includesFinal ? finalMinutes : 0;
  final totalStretch = initial + finalStretch;
  if (distanceMode) {
    return 'Inclui $totalStretch min de alongamento além da distância alvo.';
  }
  final total = value.toInt() + totalStretch;
  return 'Tempo total estimado: $total min ($totalStretch min de alongamento).';
}

IconData _iconFor(ActivityModality modality) => switch (modality) {
  ActivityModality.run => Icons.directions_run,
  ActivityModality.walk => Icons.directions_walk,
  ActivityModality.treadmill => Icons.speed,
  ActivityModality.stationaryBike => Icons.directions_bike,
  ActivityModality.jumpRope => Icons.bolt,
  ActivityModality.plank => Icons.hourglass_bottom,
  ActivityModality.pushUp => Icons.accessibility_new,
  ActivityModality.gym => Icons.fitness_center,
};

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.0,
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryContainer
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.primaryContainer
                : AppColors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? AppColors.onPrimaryFixed
                  : AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? AppColors.onPrimaryFixed
                    : AppColors.onSurfaceVariant,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
