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
    backgroundColor: AppColors.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle indicator
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    exercise.name.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Anybody',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                if (exercise.isCustom) ...[
                  IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.primaryContainer,
                      size: 22,
                    ),
                    tooltip: 'Editar',
                    onPressed: () => Navigator.pop(context, 'edit'),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                      size: 22,
                    ),
                    tooltip: 'Excluir',
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.surfaceContainerHigh,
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
                            TextButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                Navigator.pop(context, 'delete');
                              },
                              child: const Text(
                                'EXCLUIR',
                                style: TextStyle(
                                  color: Colors.redAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 4),
                ],
                IconButton(
                  icon: const Icon(
                    Icons.close,
                    color: AppColors.onSurfaceVariant,
                  ),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ExerciseMedia(exercise: exercise, height: 230),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildDetailChip(
                  Icons.fitness_center,
                  exercise.muscleGroup.toUpperCase(),
                ),
                _buildDetailChip(
                  exercise.type == 'calisthenics'
                      ? Icons.sports_gymnastics
                      : Icons.business_center,
                  exercise.type == 'calisthenics' ? 'CALISTENIA' : 'MUSCULAÇÃO',
                ),
                _buildDetailChip(
                  Icons.star_outline_rounded,
                  exercise.difficulty.toUpperCase(),
                ),
                _buildDetailChip(
                  Icons.construction_rounded,
                  exercise.equipment.toUpperCase(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'COMO EXECUTAR',
              style: TextStyle(
                fontFamily: 'Anybody',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryContainer,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              exercise.description ??
                  'Sem instruções de execução disponíveis para este exercício.',
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    },
  );
}

Widget _buildDetailChip(IconData icon, String label) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: AppColors.outlineVariant.withValues(alpha: 0.15),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.primaryContainer),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            fontFamily: 'Inter',
          ),
        ),
      ],
    ),
  );
}
