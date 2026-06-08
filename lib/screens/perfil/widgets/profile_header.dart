import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../repositories/profile_repository.dart';

class ProfileHeader extends StatefulWidget {
  const ProfileHeader({super.key});

  @override
  State<ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<ProfileHeader> {
  late String _name;

  @override
  void initState() {
    super.initState();
    _name = ProfileRepository().name;
  }

  void _showEditNameDialog() {
    final controller = TextEditingController(text: _name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Editar Nome',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody', fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Nome',
            labelStyle: const TextStyle(color: AppColors.onSurfaceVariant),
            filled: true,
            fillColor: AppColors.surfaceContainer,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primaryContainer),
            ),
          ),
          style: const TextStyle(color: AppColors.primary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCELAR', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                await ProfileRepository().setName(newName);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  setState(() => _name = newName);
                }
              }
            },
            child: const Text('SALVAR', style: TextStyle(color: AppColors.primaryContainer, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final levelInfo = ProfileRepository().levelInfo;
    final activeTitle = ProfileRepository().selectedTitle ?? levelInfo.title;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _name,
              style: const TextStyle(color: AppColors.primary, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Anybody'),
            ),
            Text(
              'NÍVEL ${levelInfo.level} • ${activeTitle.toUpperCase()}',
              style: const TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ],
        ),
        OutlinedButton.icon(
          onPressed: _showEditNameDialog,
          icon: const Icon(Icons.edit, size: 16),
          label: const Text('EDITAR'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.primaryContainer),
        ),
      ],
    );
  }
}
