import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../details/plan_detail_screen.dart';
import '../../../models/training_plan.dart';

class TrainingPlanCard extends StatelessWidget {
  final String title;
  final String level;
  final String description;
  final String duration;
  final bool isActive;
  final TrainingPlan plan;
  final bool isFollowed;
  final VoidCallback? onToggleFollow;

  const TrainingPlanCard({
    super.key,
    required this.title,
    required this.level,
    required this.description,
    required this.duration,
    required this.plan,
    this.isActive = false,
    this.isFollowed = false,
    this.onToggleFollow,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? AppColors.surfaceContainerHigh
          : AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => PlanDetailScreen(plan: plan),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: isFollowed
                ? Border.all(color: AppColors.primaryContainer, width: 2)
                : (isActive
                      ? Border.all(
                          color: AppColors.primaryContainer.withValues(
                            alpha: 0.4,
                          ),
                          width: 1,
                        )
                      : null),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isFollowed ? Icons.star : Icons.fitness_center,
                    color: isFollowed
                        ? AppColors.primaryContainer
                        : AppColors.primaryContainer,
                    size: isFollowed ? 22 : 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'LEVEL: $level',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if (isFollowed) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'SEGUINDO',
                              style: TextStyle(
                                color: AppColors.onPrimaryFixed,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (onToggleFollow != null)
                    GestureDetector(
                      onTap: onToggleFollow,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isFollowed
                              ? AppColors.outlineVariant.withValues(alpha: 0.3)
                              : AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isFollowed ? 'TROCAR' : 'SEGUIR',
                          style: TextStyle(
                            color: isFollowed
                                ? AppColors.onSurfaceVariant
                                : AppColors.onPrimaryFixed,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    duration,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
