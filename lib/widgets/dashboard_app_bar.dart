import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'profile_avatar_button.dart';
import 'sync_status_indicator.dart';

class DashboardAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DashboardAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      title: const Text(
        'STRIDE PRO',
        style: TextStyle(
          fontFamily: 'Anybody',
          fontWeight: FontWeight.w900,
          fontSize: 24,
          color: AppColors.primaryContainer,
          fontStyle: FontStyle.italic,
        ),
      ),
      actions: const [
        SyncStatusIndicator(),
        ProfileAvatarButton(),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
