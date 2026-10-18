import 'package:flutter/material.dart';
import '../../models/workout_interval.dart';
import '../../models/training_plan.dart';
import '../../models/activity_modality.dart';
import '../../repositories/custom_plan_repository.dart';
import '../../theme/app_theme.dart';

class IntervalWrapper {
  final Key key;
  WorkoutInterval interval;
  IntervalWrapper(this.interval) : key = UniqueKey();
}

class CreatePlanScreen extends StatefulWidget {
  final WorkoutSession? workoutToEdit;
  final int? editIndex;

  const CreatePlanScreen({super.key, this.workoutToEdit, this.editIndex});

  @override
  State<CreatePlanScreen> createState() => _CreatePlanScreenState();
}

class _CreatePlanScreenState extends State<CreatePlanScreen> {
  final _titleController = TextEditingController();
  final List<IntervalWrapper> _intervals = [];
  ActivityModality _selectedModality = ActivityModality.run;

  @override
  void initState() {
    super.initState();
    if (widget.workoutToEdit != null) {
      _titleController.text = widget.workoutToEdit!.title;
      _selectedModality = widget.workoutToEdit!.modality;
      _intervals.addAll(
        widget.workoutToEdit!.intervals.map((i) => IntervalWrapper(i)),
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _applyTemplate(String type) {
    setState(() {
      _intervals.clear();
      if (type == 'simple') {
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 300),
          ),
        );
        for (int i = 0; i < 5; i++) {
          _intervals.add(
            IntervalWrapper(
              WorkoutInterval(type: ActivityType.run, durationSeconds: 60),
            ),
          );
          _intervals.add(
            IntervalWrapper(
              WorkoutInterval(type: ActivityType.walk, durationSeconds: 60),
            ),
          );
        }
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 300),
          ),
        );
      } else if (type == 'pyramid') {
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 300),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.run, durationSeconds: 60),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 60),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.run, durationSeconds: 120),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 60),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.run, durationSeconds: 180),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 60),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.run, durationSeconds: 120),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 60),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.run, durationSeconds: 60),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 300),
          ),
        );
      } else if (type == 'easy') {
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 600),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.run, durationSeconds: 900),
          ),
        );
        _intervals.add(
          IntervalWrapper(
            WorkoutInterval(type: ActivityType.walk, durationSeconds: 300),
          ),
        );
      }
    });
  }

  String _formatInterval(WorkoutInterval i) {
    if (i.repetitions != null) {
      return '${i.repetitions} reps';
    } else if (i.durationSeconds != null) {
      final minutes = i.durationSeconds! ~/ 60;
      final seconds = i.durationSeconds! % 60;
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')} min';
    } else if (i.distanceKm != null) {
      return '${i.distanceKm!.toStringAsFixed(2)} km';
    }
    return '';
  }

  String _calculateTotalSummary() {
    int totalSeconds = 0;
    double totalDistance = 0.0;
    int totalReps = 0;
    for (var i in _intervals) {
      if (i.interval.durationSeconds != null) {
        totalSeconds += i.interval.durationSeconds!;
      }
      if (i.interval.distanceKm != null) {
        totalDistance += i.interval.distanceKm!;
      }
      if (i.interval.repetitions != null) totalReps += i.interval.repetitions!;
    }

    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;

    List<String> parts = [];
    if (totalSeconds > 0) {
      parts.add(
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')} min',
      );
    }
    if (totalDistance > 0) {
      parts.add('${totalDistance.toStringAsFixed(2)} km');
    }
    if (totalReps > 0) {
      parts.add('$totalReps reps');
    }

    if (parts.isEmpty) return '00:00';
    return parts.join(' + ');
  }

  void _showIntervalBottomSheet({int? editIndex}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      isScrollControlled: true,
      builder: (context) {
        return _IntervalFormSheet(
          modality: _selectedModality,
          intervalToEdit: editIndex != null
              ? _intervals[editIndex].interval
              : null,
          onSave: (newInterval) {
            setState(() {
              if (editIndex != null) {
                _intervals[editIndex].interval = newInterval;
              } else {
                _intervals.add(IntervalWrapper(newInterval));
              }
            });
          },
        );
      },
    );
  }

  void _showQuickGeneratorBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      isScrollControlled: true,
      builder: (context) {
        return _QuickGeneratorSheet(
          modality: _selectedModality,
          onGenerate:
              ({
                required int runSeconds,
                required int walkSeconds,
                required int repetitions,
                required bool includeWarmup,
                required bool includeCooldown,
              }) {
                setState(() {
                  final isPushUpModality =
                      _selectedModality == ActivityModality.pushUp;
                  final warmupSeconds =
                      _selectedModality == ActivityModality.plank
                      ? 60
                      : ((_selectedModality == ActivityModality.jumpRope ||
                                isPushUpModality)
                            ? 120
                            : 300);
                  if (includeWarmup) {
                    _intervals.add(
                      IntervalWrapper(
                        WorkoutInterval(
                          type: ActivityType.walk,
                          durationSeconds: warmupSeconds,
                        ),
                      ),
                    );
                  }
                  for (int i = 0; i < repetitions; i++) {
                    if (isPushUpModality) {
                      _intervals.add(
                        IntervalWrapper(
                          WorkoutInterval(
                            type: ActivityType.run,
                            repetitions: runSeconds,
                          ),
                        ),
                      );
                    } else {
                      _intervals.add(
                        IntervalWrapper(
                          WorkoutInterval(
                            type: ActivityType.run,
                            durationSeconds: runSeconds,
                          ),
                        ),
                      );
                    }
                    _intervals.add(
                      IntervalWrapper(
                        WorkoutInterval(
                          type: ActivityType.walk,
                          durationSeconds: walkSeconds,
                        ),
                      ),
                    );
                  }
                  if (includeCooldown) {
                    _intervals.add(
                      IntervalWrapper(
                        WorkoutInterval(
                          type: ActivityType.walk,
                          durationSeconds: warmupSeconds,
                        ),
                      ),
                    );
                  }
                });
              },
        );
      },
    );
  }

  Widget _buildTemplateChip(String label, String templateType) {
    return ActionChip(
      backgroundColor: AppColors.surfaceContainerHigh,
      side: const BorderSide(color: AppColors.outlineVariant),
      label: Text(
        label,
        style: const TextStyle(color: AppColors.primary, fontSize: 11),
      ),
      onPressed: () => _applyTemplate(templateType),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isFormValid =
        _titleController.text.trim().isNotEmpty && _intervals.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: Text(
          widget.editIndex != null ? 'EDITAR TREINO' : 'CRIAR TREINO',
          style: const TextStyle(
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontFamily: 'Anybody',
                      fontSize: 18,
                    ),
                    decoration: InputDecoration(
                      labelText: 'NOME DO TREINO',
                      labelStyle: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(
                          color: AppColors.primaryContainer,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: const BorderSide(
                          color: AppColors.outlineVariant,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceContainerLow,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'MODALIDADE',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        _buildModalityOption(
                          ActivityModality.run,
                          Icons.directions_run,
                          'Corrida',
                        ),
                        const SizedBox(width: 8),
                        _buildModalityOption(
                          ActivityModality.walk,
                          Icons.directions_walk,
                          'Caminhada',
                        ),
                        const SizedBox(width: 8),
                        _buildModalityOption(
                          ActivityModality.treadmill,
                          Icons.speed,
                          'Esteira',
                        ),
                        const SizedBox(width: 8),
                        _buildModalityOption(
                          ActivityModality.stationaryBike,
                          Icons.directions_bike,
                          'Ergométrica',
                        ),
                        const SizedBox(width: 8),
                        _buildModalityOption(
                          ActivityModality.plank,
                          Icons.fitness_center,
                          'Prancha',
                        ),
                        const SizedBox(width: 8),
                        _buildModalityOption(
                          ActivityModality.jumpRope,
                          Icons.bolt,
                          'Pular Corda',
                        ),
                        const SizedBox(width: 8),
                        _buildModalityOption(
                          ActivityModality.pushUp,
                          Icons.accessibility_new,
                          'Flexão',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    children: [
                      const Text(
                        'TEMPLATES:',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildTemplateChip('Intervalado 1m', 'simple'),
                              const SizedBox(width: 8),
                              _buildTemplateChip('Pirâmide', 'pyramid'),
                              const SizedBox(width: 8),
                              _buildTemplateChip('Trote Fácil', 'easy'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            const Text(
                              'INTERVALOS',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_intervals.length}',
                              style: const TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryContainer,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          width: 1,
                          height: 32,
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        Column(
                          children: [
                            const Text(
                              'DURAÇÃO ESTIMADA',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _calculateTotalSummary(),
                              style: const TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'INTERVALOS DO TREINO',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Anybody',
                          color: AppColors.primary,
                        ),
                      ),
                      if (_intervals.isNotEmpty)
                        const Text(
                          '(Arraste para reordenar)',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_intervals.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.1,
                          ),
                        ),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.format_list_bulleted,
                            color: AppColors.outlineVariant,
                            size: 40,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Nenhum intervalo adicionado.',
                            style: TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _intervals.length,
                      onReorderItem: (oldIndex, newIndex) {
                        setState(() {
                          final item = _intervals.removeAt(oldIndex);
                          _intervals.insert(newIndex, item);
                        });
                      },
                      itemBuilder: (context, index) {
                        final i = _intervals[index].interval;
                        final isRun = i.type == ActivityType.run;
                        final isBike =
                            _selectedModality ==
                            ActivityModality.stationaryBike;
                        final isPlank =
                            _selectedModality == ActivityModality.plank;
                        final isJumpRope =
                            _selectedModality == ActivityModality.jumpRope;
                        final isPushUp =
                            _selectedModality == ActivityModality.pushUp;
                        final isWalkModality =
                            _selectedModality == ActivityModality.walk;

                        final IconData intervalIcon;
                        final String intervalTitle;
                        if (isBike) {
                          intervalIcon = Icons.directions_bike;
                          intervalTitle = isRun
                              ? 'PEDALADA FORTE'
                              : 'PEDALADA LEVE';
                        } else if (isPlank) {
                          intervalIcon = Icons.fitness_center;
                          intervalTitle = isRun ? 'PRANCHA' : 'DESCANSO';
                        } else if (isJumpRope) {
                          intervalIcon = Icons.bolt;
                          intervalTitle = isRun ? 'SALTO DE CORDA' : 'DESCANSO';
                        } else if (isPushUp) {
                          intervalIcon = Icons.accessibility_new;
                          intervalTitle = isRun ? 'FLEXÕES' : 'DESCANSO';
                        } else if (isWalkModality) {
                          intervalIcon = Icons.directions_walk;
                          intervalTitle = isRun
                              ? 'CAMINHADA RÁPIDA'
                              : 'CAMINHADA';
                        } else {
                          intervalIcon = isRun
                              ? Icons.directions_run
                              : Icons.directions_walk;
                          intervalTitle = isRun ? 'CORRIDA' : 'CAMINHADA';
                        }

                        return Card(
                          key: _intervals[index].key,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          color: AppColors.surfaceContainer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: AppColors.outlineVariant.withValues(
                                alpha: 0.15,
                              ),
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isRun
                                    ? AppColors.primaryContainer.withValues(
                                        alpha: 0.1,
                                      )
                                    : AppColors.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                intervalIcon,
                                color: isRun
                                    ? AppColors.primaryContainer
                                    : AppColors.onSurfaceVariant,
                              ),
                            ),
                            title: Text(
                              intervalTitle,
                              style: const TextStyle(
                                fontFamily: 'Anybody',
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.primary,
                              ),
                            ),
                            subtitle: Text(
                              _formatInterval(i),
                              style: const TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 13,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: AppColors.primaryContainer,
                                    size: 20,
                                  ),
                                  onPressed: () => _showIntervalBottomSheet(
                                    editIndex: index,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.redAccent,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _intervals.removeAt(index);
                                    });
                                  },
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.drag_handle,
                                  color: AppColors.outlineVariant,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _showQuickGeneratorBottomSheet,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AppColors.primaryContainer,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'GERAR SÉRIES',
                          style: TextStyle(
                            color: AppColors.primaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showIntervalBottomSheet(),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'ADD INTERVALO',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: isFormValid
                      ? () async {
                          final workoutSession = WorkoutSession(
                            title: _titleController.text,
                            modality: _selectedModality,
                            intervals: _intervals
                                .map((wrapper) => wrapper.interval)
                                .toList(),
                          );
                          final navigator = Navigator.of(context);
                          if (widget.editIndex != null) {
                            await CustomPlanRepository().updateCustomWorkout(
                              widget.editIndex!,
                              workoutSession,
                            );
                          } else {
                            await CustomPlanRepository().addCustomWorkout(
                              workoutSession,
                            );
                          }
                          navigator.pop();
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryFixed,
                    disabledBackgroundColor: AppColors.surfaceContainerHigh,
                    disabledForegroundColor: AppColors.onSurfaceVariant
                        .withValues(alpha: 0.5),
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    widget.editIndex != null
                        ? 'SALVAR ALTERAÇÕES'
                        : 'SALVAR TREINO',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModalityOption(
    ActivityModality modality,
    IconData icon,
    String label,
  ) {
    final isSelected = _selectedModality == modality;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedModality = modality;
          // Clean up intervals that are distance-based if moving to stationaryBike or plank
          if (modality == ActivityModality.stationaryBike ||
              modality == ActivityModality.treadmill ||
              modality == ActivityModality.plank ||
              modality == ActivityModality.jumpRope ||
              modality == ActivityModality.pushUp) {
            for (var item in _intervals) {
              if (item.interval.distanceKm != null) {
                item.interval = WorkoutInterval(
                  type: item.interval.type,
                  durationSeconds: 300, // Default to 5 minutes duration
                );
              }
            }
          }
        });
      },
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryContainer
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryContainer
                : AppColors.outlineVariant.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? AppColors.onPrimaryFixed
                  : AppColors.onSurfaceVariant,
              size: 24,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? AppColors.onPrimaryFixed
                    : AppColors.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntervalFormSheet extends StatefulWidget {
  final ActivityModality modality;
  final WorkoutInterval? intervalToEdit;
  final Function(WorkoutInterval) onSave;

  const _IntervalFormSheet({
    required this.modality,
    this.intervalToEdit,
    required this.onSave,
  });

  @override
  State<_IntervalFormSheet> createState() => _IntervalFormSheetState();
}

class _IntervalFormSheetState extends State<_IntervalFormSheet> {
  late ActivityType type;
  late bool isDistance;
  late double durationMinutes;
  late double distanceKm;
  late int repCount;

  late TextEditingController minutesController;
  late TextEditingController secondsController;
  late TextEditingController distanceController;
  late TextEditingController repController;

  bool get _isRepsOnly => widget.modality == ActivityModality.pushUp;
  bool get _isTimeOnly =>
      widget.modality == ActivityModality.stationaryBike ||
      widget.modality == ActivityModality.treadmill ||
      widget.modality == ActivityModality.plank ||
      widget.modality == ActivityModality.jumpRope ||
      widget.modality == ActivityModality.pushUp;

  @override
  void initState() {
    super.initState();
    if (widget.intervalToEdit != null) {
      final item = widget.intervalToEdit!;
      type = item.type;
      isDistance = _isTimeOnly ? false : (item.distanceKm != null);
      if (item.repetitions != null) {
        repCount = item.repetitions!;
        durationMinutes = 5.0;
        distanceKm = 1.0;
      } else if (isDistance) {
        distanceKm = item.distanceKm!;
        durationMinutes = 5.0;
        repCount = 10;
      } else {
        durationMinutes = item.durationSeconds! / 60.0;
        distanceKm = 1.0;
        repCount = 10;
      }
    } else {
      type = ActivityType.run;
      isDistance = false;
      durationMinutes = 5.0;
      distanceKm = 1.0;
      repCount = 10;
    }

    minutesController = TextEditingController(
      text: durationMinutes.floor().toString(),
    );
    secondsController = TextEditingController(
      text: ((durationMinutes - durationMinutes.floor()) * 60)
          .round()
          .toString()
          .padLeft(2, '0'),
    );
    distanceController = TextEditingController(
      text: distanceKm.toStringAsFixed(2),
    );
    repController = TextEditingController(text: repCount.toString());
  }

  @override
  void dispose() {
    minutesController.dispose();
    secondsController.dispose();
    distanceController.dispose();
    repController.dispose();
    super.dispose();
  }

  void _syncTextFromTimeSlider(double value) {
    durationMinutes = value;
    minutesController.text = durationMinutes.floor().toString();
    secondsController.text = ((durationMinutes - durationMinutes.floor()) * 60)
        .round()
        .toString()
        .padLeft(2, '0');
  }

  void _syncTextFromDistanceSlider(double value) {
    distanceKm = value;
    distanceController.text = distanceKm.toStringAsFixed(2);
  }

  void _syncTimeSliderFromText() {
    final min = int.tryParse(minutesController.text) ?? 0;
    final sec = int.tryParse(secondsController.text) ?? 0;
    double val = min + (sec / 60.0);
    if (val < 0.1) val = 0.1;
    setState(() {
      durationMinutes = val;
    });
  }

  void _syncDistanceSliderFromText() {
    double val = double.tryParse(distanceController.text) ?? 0.0;
    if (val < 0.01) val = 0.01;
    setState(() {
      distanceKm = val;
    });
  }

  void _syncRepSliderFromText() {
    int val = int.tryParse(repController.text) ?? 1;
    if (val < 1) val = 1;
    setState(() {
      repCount = val;
    });
  }

  Widget _buildNumericField({
    required TextEditingController controller,
    required String label,
    required VoidCallback onChanged,
    double width = 80,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => onChanged(),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 8,
            horizontal: 4,
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.primaryContainer,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.outlineVariant,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          filled: true,
          fillColor: AppColors.surfaceContainerLow,
        ),
      ),
    );
  }

  Widget _buildPresetChip(String label, VoidCallback onPressed) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        backgroundColor: AppColors.surfaceContainerHigh,
        side: const BorderSide(color: AppColors.outlineVariant),
        label: Text(
          label,
          style: const TextStyle(color: AppColors.primary, fontSize: 12),
        ),
        onPressed: onPressed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBike = widget.modality == ActivityModality.stationaryBike;
    final isPlank = widget.modality == ActivityModality.plank;
    final isJumpRope = widget.modality == ActivityModality.jumpRope;
    final isPushUp = widget.modality == ActivityModality.pushUp;
    final isWalkModality = widget.modality == ActivityModality.walk;

    final String runLabel;
    final String walkLabel;
    if (isBike) {
      runLabel = 'PEDALADA FORTE';
      walkLabel = 'PEDALADA LEVE';
    } else if (isPlank) {
      runLabel = 'PRANCHA';
      walkLabel = 'DESCANSO';
    } else if (isJumpRope) {
      runLabel = 'SALTO DE CORDA';
      walkLabel = 'DESCANSO';
    } else if (isPushUp) {
      runLabel = 'FLEXÕES';
      walkLabel = 'DESCANSO';
    } else if (isWalkModality) {
      runLabel = 'CAMINHADA RÁPIDA';
      walkLabel = 'CAMINHADA';
    } else {
      runLabel = 'CORRIDA';
      walkLabel = 'CAMINHADA';
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.intervalToEdit != null
                    ? 'EDITAR INTERVALO'
                    : 'ADICIONAR INTERVALO',
                style: const TextStyle(
                  fontFamily: 'Anybody',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.close,
                  color: AppColors.onSurfaceVariant,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          const Text(
            'TIPO DE ATIVIDADE',
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => type = ActivityType.run),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: type == ActivityType.run
                          ? AppColors.primaryContainer
                          : AppColors.surfaceContainerHigh,
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(8),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      runLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: type == ActivityType.run
                            ? AppColors.onPrimaryFixed
                            : AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => type = ActivityType.walk),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: type == ActivityType.walk
                          ? AppColors.primaryContainer
                          : AppColors.surfaceContainerHigh,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(8),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      walkLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: type == ActivityType.walk
                            ? AppColors.onPrimaryFixed
                            : AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (!isBike && !isPlank && !isJumpRope && !isPushUp) ...[
            const Text(
              'MÉTRICA DO INTERVALO',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => isDistance = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: !isDistance
                            ? AppColors.surfaceContainerHighest
                            : AppColors.surfaceContainerLow,
                        border: Border.all(
                          color: !isDistance
                              ? AppColors.primaryContainer
                              : Colors.transparent,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'TEMPO',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: !isDistance
                              ? AppColors.primaryContainer
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => isDistance = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isDistance
                            ? AppColors.surfaceContainerHighest
                            : AppColors.surfaceContainerLow,
                        border: Border.all(
                          color: isDistance
                              ? AppColors.primaryContainer
                              : Colors.transparent,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'DISTÂNCIA',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isDistance
                              ? AppColors.primaryContainer
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],

          if (_isRepsOnly) ...[
            const Text(
              'REPETIÇÕES',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: _buildNumericField(
                controller: repController,
                label: 'REPS',
                onChanged: _syncRepSliderFromText,
              ),
            ),
            const SizedBox(height: 16),
            Slider(
              value: repCount.toDouble().clamp(1.0, 100.0),
              min: 1,
              max: 100,
              divisions: 99,
              activeColor: AppColors.primaryContainer,
              inactiveColor: AppColors.surfaceContainerHigh,
              onChanged: (v) {
                setState(() {
                  repCount = v.round();
                  repController.text = repCount.toString();
                });
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'PRESETS RÁPIDOS',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildPresetChip(
                    '5',
                    () => setState(() {
                      repCount = 5;
                      repController.text = '5';
                    }),
                  ),
                  _buildPresetChip(
                    '10',
                    () => setState(() {
                      repCount = 10;
                      repController.text = '10';
                    }),
                  ),
                  _buildPresetChip(
                    '15',
                    () => setState(() {
                      repCount = 15;
                      repController.text = '15';
                    }),
                  ),
                  _buildPresetChip(
                    '20',
                    () => setState(() {
                      repCount = 20;
                      repController.text = '20';
                    }),
                  ),
                  _buildPresetChip(
                    '25',
                    () => setState(() {
                      repCount = 25;
                      repController.text = '25';
                    }),
                  ),
                  _buildPresetChip(
                    '30',
                    () => setState(() {
                      repCount = 30;
                      repController.text = '30';
                    }),
                  ),
                  _buildPresetChip(
                    '50',
                    () => setState(() {
                      repCount = 50;
                      repController.text = '50';
                    }),
                  ),
                  _buildPresetChip(
                    '100',
                    () => setState(() {
                      repCount = 100;
                      repController.text = '100';
                    }),
                  ),
                ],
              ),
            ),
          ] else ...[
            const Text(
              'VALOR DO INTERVALO',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: isDistance
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildNumericField(
                          controller: distanceController,
                          label: 'KM',
                          onChanged: _syncDistanceSliderFromText,
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'km',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildNumericField(
                          controller: minutesController,
                          label: 'MINUTOS',
                          onChanged: _syncTimeSliderFromText,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          ':',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildNumericField(
                          controller: secondsController,
                          label: 'SEGUNDOS',
                          onChanged: _syncTimeSliderFromText,
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),

            Slider(
              value: isDistance
                  ? distanceKm.clamp(0.1, 10.0)
                  : durationMinutes.clamp(0.1, 45.0),
              min: isDistance ? 0.1 : 0.5,
              max: isDistance ? 10.0 : 45.0,
              divisions: isDistance ? 99 : 89,
              activeColor: AppColors.primaryContainer,
              inactiveColor: AppColors.surfaceContainerHigh,
              onChanged: (v) {
                setState(() {
                  if (isDistance) {
                    _syncTextFromDistanceSlider(v);
                  } else {
                    _syncTextFromTimeSlider(v);
                  }
                });
              },
            ),

            const SizedBox(height: 12),
            const Text(
              'PRESETS RÁPIDOS',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            if (!isDistance)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildPresetChip(
                      '30s',
                      () => setState(() => _syncTextFromTimeSlider(0.5)),
                    ),
                    _buildPresetChip(
                      '1m',
                      () => setState(() => _syncTextFromTimeSlider(1.0)),
                    ),
                    _buildPresetChip(
                      '2m',
                      () => setState(() => _syncTextFromTimeSlider(2.0)),
                    ),
                    _buildPresetChip(
                      '3m',
                      () => setState(() => _syncTextFromTimeSlider(3.0)),
                    ),
                    _buildPresetChip(
                      '5m',
                      () => setState(() => _syncTextFromTimeSlider(5.0)),
                    ),
                    _buildPresetChip(
                      '10m',
                      () => setState(() => _syncTextFromTimeSlider(10.0)),
                    ),
                  ],
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildPresetChip(
                      '100m',
                      () => setState(() => _syncTextFromDistanceSlider(0.1)),
                    ),
                    _buildPresetChip(
                      '400m',
                      () => setState(() => _syncTextFromDistanceSlider(0.4)),
                    ),
                    _buildPresetChip(
                      '800m',
                      () => setState(() => _syncTextFromDistanceSlider(0.8)),
                    ),
                    _buildPresetChip(
                      '1km',
                      () => setState(() => _syncTextFromDistanceSlider(1.0)),
                    ),
                    _buildPresetChip(
                      '2km',
                      () => setState(() => _syncTextFromDistanceSlider(2.0)),
                    ),
                    _buildPresetChip(
                      '5km',
                      () => setState(() => _syncTextFromDistanceSlider(5.0)),
                    ),
                  ],
                ),
              ),
          ],

          const SizedBox(height: 32),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.outlineVariant),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'CANCELAR',
                    style: TextStyle(color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final newInterval = _isRepsOnly
                        ? WorkoutInterval(type: type, repetitions: repCount)
                        : (isDistance
                              ? WorkoutInterval(
                                  type: type,
                                  distanceKm: double.parse(
                                    distanceKm.toStringAsFixed(2),
                                  ),
                                )
                              : WorkoutInterval(
                                  type: type,
                                  durationSeconds: (durationMinutes * 60)
                                      .round(),
                                ));

                    widget.onSave(newInterval);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryFixed,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'SALVAR',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickGeneratorSheet extends StatefulWidget {
  final ActivityModality modality;
  final Function({
    required int runSeconds,
    required int walkSeconds,
    required int repetitions,
    required bool includeWarmup,
    required bool includeCooldown,
  })
  onGenerate;

  const _QuickGeneratorSheet({
    required this.modality,
    required this.onGenerate,
  });

  @override
  State<_QuickGeneratorSheet> createState() => _QuickGeneratorSheetState();
}

class _QuickGeneratorSheetState extends State<_QuickGeneratorSheet> {
  final runMinController = TextEditingController(text: '1');
  final runSecController = TextEditingController(text: '00');
  final walkMinController = TextEditingController(text: '1');
  final walkSecController = TextEditingController(text: '00');
  final repsController = TextEditingController(text: '5');

  bool includeWarmup = true;
  bool includeCooldown = true;

  @override
  void dispose() {
    runMinController.dispose();
    runSecController.dispose();
    walkMinController.dispose();
    walkSecController.dispose();
    repsController.dispose();
    super.dispose();
  }

  Widget _buildNumericField({
    required TextEditingController controller,
    required String label,
    double width = 80,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 8,
            horizontal: 4,
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.primaryContainer,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: AppColors.outlineVariant,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          filled: true,
          fillColor: AppColors.surfaceContainerLow,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBike = widget.modality == ActivityModality.stationaryBike;
    final isPlank = widget.modality == ActivityModality.plank;
    final isJumpRope = widget.modality == ActivityModality.jumpRope;
    final isPushUp = widget.modality == ActivityModality.pushUp;
    final isWalkModality = widget.modality == ActivityModality.walk;

    final String runTimeLabel = isPlank
        ? 'Tempo de Prancha'
        : (isJumpRope
              ? 'Tempo de Salto'
              : (isPushUp
                    ? 'Repetições por Série'
                    : (isBike
                          ? 'Tempo de Pedalada Forte'
                          : (isWalkModality
                                ? 'Tempo de Caminhada Rápida'
                                : 'Tempo de Corrida'))));

    final String walkTimeLabel = (isPlank || isJumpRope || isPushUp)
        ? 'Tempo de Descanso'
        : (isBike
              ? 'Tempo de Pedalada Leve'
              : (isWalkModality
                    ? 'Tempo de Caminhada Leve'
                    : 'Tempo de Descanso'));

    final String warmupLabel = isPlank
        ? 'Incluir Alongamento Inicial (1 min)'
        : ((isJumpRope || isPushUp)
              ? 'Incluir Aquecimento (2 min)'
              : (isBike
                    ? 'Incluir Aquecimento (5 min Pedalada Leve)'
                    : (isWalkModality
                          ? 'Incluir Aquecimento (5 min Caminhada Leve)'
                          : 'Incluir Aquecimento (5 min Caminhada)')));

    final String cooldownLabel = isPlank
        ? 'Incluir Alongamento Final (1 min)'
        : ((isJumpRope || isPushUp)
              ? 'Incluir Desaquecimento (2 min)'
              : (isBike
                    ? 'Incluir Desaquecimento (5 min Pedalada Leve)'
                    : (isWalkModality
                          ? 'Incluir Desaquecimento (5 min Caminhada Leve)'
                          : 'Incluir Desaquecimento (5 min Caminhada)')));

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'GERADOR RÁPIDO DE SÉRIES',
                style: TextStyle(
                  fontFamily: 'Anybody',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.close,
                  color: AppColors.onSurfaceVariant,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (isPushUp) ...[
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Repetições por Série',
                    style: TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _buildNumericField(
                  controller: runMinController,
                  label: 'REPS',
                  width: 100,
                ),
              ],
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    runTimeLabel,
                    style: const TextStyle(
                      color: AppColors.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _buildNumericField(
                  controller: runMinController,
                  label: 'MINUTOS',
                ),
                const SizedBox(width: 8),
                const Text(
                  ':',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                _buildNumericField(
                  controller: runSecController,
                  label: 'SEGUNDOS',
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Text(
                  walkTimeLabel,
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildNumericField(
                controller: walkMinController,
                label: 'MINUTOS',
              ),
              const SizedBox(width: 8),
              const Text(
                ':',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              _buildNumericField(
                controller: walkSecController,
                label: 'SEGUNDOS',
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Text(
                  isPushUp ? 'Número de Séries' : 'Número de Repetições',
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildNumericField(
                controller: repsController,
                label: 'SÉRIES',
                width: 100,
              ),
            ],
          ),
          const SizedBox(height: 16),

          SwitchListTile(
            activeThumbColor: AppColors.primaryContainer,
            contentPadding: EdgeInsets.zero,
            title: Text(
              warmupLabel,
              style: const TextStyle(color: AppColors.onSurface, fontSize: 14),
            ),
            value: includeWarmup,
            onChanged: (v) => setState(() => includeWarmup = v),
          ),
          SwitchListTile(
            activeThumbColor: AppColors.primaryContainer,
            contentPadding: EdgeInsets.zero,
            title: Text(
              cooldownLabel,
              style: const TextStyle(color: AppColors.onSurface, fontSize: 14),
            ),
            value: includeCooldown,
            onChanged: (v) => setState(() => includeCooldown = v),
          ),

          const SizedBox(height: 24),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.outlineVariant),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'CANCELAR',
                    style: TextStyle(color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final isPushUp = widget.modality == ActivityModality.pushUp;
                    final runMin = int.tryParse(runMinController.text) ?? 0;
                    final runSec = int.tryParse(runSecController.text) ?? 0;
                    final walkMin = int.tryParse(walkMinController.text) ?? 0;
                    final walkSec = int.tryParse(walkSecController.text) ?? 0;
                    final reps = int.tryParse(repsController.text) ?? 1;

                    widget.onGenerate(
                      runSeconds: isPushUp ? runMin : (runMin * 60) + runSec,
                      walkSeconds: (walkMin * 60) + walkSec,
                      repetitions: reps,
                      includeWarmup: includeWarmup,
                      includeCooldown: includeCooldown,
                    );
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryFixed,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'GERAR SÉRIE',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
