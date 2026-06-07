import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Alex Rivera', style: TextStyle(color: AppColors.primary, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Anybody')),
            Text('NÍVEL 24 CORREDOR DE ELITE', style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
        OutlinedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.edit, size: 16),
          label: const Text('EDITAR'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.primaryContainer),
        ),
      ],
    );
  }
}
