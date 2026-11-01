import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

class IntervalProgressBar extends StatelessWidget {
  final List<double> intervals; // minutes per segment

  const IntervalProgressBar({super.key, required this.intervals});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: AppColors.surfaceVariant,
      ),
      child: Row(
        children: intervals.map((duration) {
          final flex = duration.toInt();
          return Expanded(
            flex: flex,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 1),
              color: AppColors.primaryContainer,
              child: Center(
                child: Text(
                  duration.toString().replaceAll('.0', ''),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onPrimaryFixed,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
