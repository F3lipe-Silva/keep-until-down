import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../models/gym_workout.dart';
import 'exercise_media.dart';

Future<String?> showExerciseDetailSheet(
  BuildContext context,
  GymExercise exercise,
) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      final muscleColor = _getMuscleColor(exercise.muscleGroup);

      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerHigh,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              offset: const Offset(0, -4),
              blurRadius: 20,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Drag Handle
            Center(
              child: Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Modal Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: muscleColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: muscleColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Icon(
                      Icons.fitness_center_rounded,
                      color: muscleColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exercise.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Anybody',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${exercise.muscleGroup.toUpperCase()} • ${exercise.equipment.toUpperCase()}',
                          style: TextStyle(
                            color: muscleColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (exercise.isCustom) ...[
                    IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.primaryContainer,
                        size: 20,
                      ),
                      tooltip: 'Editar Exercício',
                      onPressed: () => Navigator.pop(context, 'edit'),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.redAccent,
                        size: 20,
                      ),
                      tooltip: 'Excluir Exercício',
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: AppColors.surfaceContainerHigh,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            title: const Text(
                              'Excluir Exercício',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontFamily: 'Anybody',
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            content: Text(
                              'Deseja excluir "${exercise.name}" permanentemente?',
                              style: const TextStyle(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text(
                                  'CANCELAR',
                                  style: TextStyle(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  Navigator.pop(context, 'delete');
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.redAccent.withValues(
                                    alpha: 0.2,
                                  ),
                                  foregroundColor: Colors.redAccent,
                                  elevation: 0,
                                ),
                                child: const Text(
                                  'EXCLUIR',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.2,
                          ),
                        ),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: AppColors.onSurfaceVariant,
                        size: 18,
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.outlineVariant, height: 1),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Exercise Preview Visual Box
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.2,
                          ),
                        ),
                      ),
                      child: ExerciseMedia(
                        exercise: exercise,
                        height: 200,
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Quick Badges Row
                    Row(
                      children: [
                        Expanded(
                          child: _buildDetailCard(
                            icon: Icons.fitness_center_rounded,
                            label: 'MÚSCULO ALVO',
                            value: exercise.muscleGroup,
                            accentColor: muscleColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildDetailCard(
                            icon: exercise.type == 'calisthenics'
                                ? Icons.sports_gymnastics
                                : Icons.handyman_rounded,
                            label: 'MODALIDADE',
                            value: exercise.type == 'calisthenics'
                                ? 'Calistenia'
                                : 'Musculação',
                            accentColor: AppColors.primaryContainer,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Expanded(
                          child: _buildDetailCard(
                            icon: Icons.construction_rounded,
                            label: 'EQUIPAMENTO',
                            value: exercise.equipment,
                            accentColor: Colors.amberAccent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildDetailCard(
                            icon: Icons.speed_rounded,
                            label: 'DIFICULDADE',
                            value: exercise.difficulty,
                            accentColor: Colors.tealAccent,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Execution Instructions Section
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.2,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.menu_book_rounded,
                                color: AppColors.primaryContainer,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'COMO EXECUTAR CORRETAMENTE',
                                style: TextStyle(
                                  fontFamily: 'Anybody',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryContainer,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            exercise.description != null &&
                                    exercise.description!.trim().isNotEmpty
                                ? exercise.description!
                                : 'Mantenha a postura alinhada, contraia o abdômen e controle a fase excêntrica e concêntrica do movimento durante todas as repetições.',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 13.5,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Posture & Safety Tips Box
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(
                          alpha: 0.08,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.primaryContainer.withValues(
                            alpha: 0.25,
                          ),
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            color: AppColors.primaryContainer,
                            size: 18,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Dica: Ajuste a carga de modo a atingir a falha ou proximidade dela dentro da faixa de repetições planejada, sem comprometer a técnica.',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 12,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Close Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: AppColors.onPrimaryFixed,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'ENTENDI',
                          style: TextStyle(
                            fontFamily: 'Anybody',
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

Widget _buildDetailCard({
  required IconData icon,
  required String label,
  required String value,
  required Color accentColor,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: AppColors.outlineVariant.withValues(alpha: 0.15),
      ),
    ),
    child: Row(
      children: [
        Icon(icon, size: 16, color: accentColor),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 8.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Color _getMuscleColor(String group) {
  switch (group.toLowerCase()) {
    case 'peito':
      return const Color(0xFF38BDF8); // sky blue
    case 'costas':
      return const Color(0xFF34D399); // emerald
    case 'pernas':
      return const Color(0xFFA78BFA); // purple
    case 'ombros':
      return const Color(0xFFFBBF24); // amber
    case 'bíceps':
    case 'biceps':
      return const Color(0xFFF472B6); // pink
    case 'tríceps':
    case 'triceps':
      return const Color(0xFFFB923C); // orange
    case 'abdômen':
    case 'abdomen':
      return const Color(0xFF2DD4BF); // teal
    default:
      return AppColors.primaryContainer;
  }
}
