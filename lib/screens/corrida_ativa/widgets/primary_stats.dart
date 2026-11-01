import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

class PrimaryStats extends StatelessWidget {
  final String distance;
  const PrimaryStats({super.key, required this.distance});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'DISTANCE',
          style: TextStyle(
            color: AppColors.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              distance,
              style: const TextStyle(
                color: AppColors.primaryContainer,
                fontSize: 84,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
              ),
            ),
            const Text(
              'KM',
              style: TextStyle(
                color: AppColors.primaryContainer,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
