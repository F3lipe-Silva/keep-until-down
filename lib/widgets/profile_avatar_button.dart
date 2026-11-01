import 'dart:io';

import 'package:flutter/material.dart';

import '../repositories/profile_repository.dart';
import '../screens/perfil/perfil_screen.dart';
import '../services/appwrite_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// Circular shortcut to the profile. It lives in the top bar of the main tabs
/// so the bottom navigation can stay focused on the primary destinations.
/// Displays user's uploaded photo if available, or initials as fallback.
class ProfileAvatarButton extends StatefulWidget {
  const ProfileAvatarButton({super.key, this.size = 40});

  final double size;

  @override
  State<ProfileAvatarButton> createState() => _ProfileAvatarButtonState();
}

class _ProfileAvatarButtonState extends State<ProfileAvatarButton> {
  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  Widget _buildAvatarContent(String? photoPath, String initials) {
    if (photoPath != null && photoPath.isNotEmpty) {
      if (photoPath.startsWith('http://') || photoPath.startsWith('https://')) {
        return Image.network(
          photoPath,
          fit: BoxFit.cover,
          width: widget.size,
          height: widget.size,
          errorBuilder: (context, error, stackTrace) =>
              _buildFallback(initials),
        );
      }
      final file = File(photoPath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          width: widget.size,
          height: widget.size,
          errorBuilder: (context, error, stackTrace) =>
              _buildFallback(initials),
        );
      }
    }
    final auth = AuthService();
    if (auth.isAuthenticated && auth.user != null) {
      final remoteUrl =
          '${AppwriteService.endpoint}/storage/buckets/user_avatars/files/u_${auth.user!.id}/view?project=${AppwriteService.projectId}';
      return Image.network(
        remoteUrl,
        fit: BoxFit.cover,
        width: widget.size,
        height: widget.size,
        errorBuilder: (context, error, stackTrace) => _buildFallback(initials),
      );
    }
    return _buildFallback(initials);
  }

  Widget _buildFallback(String initials) {
    if (initials.isEmpty) {
      return Icon(
        Icons.person_outline,
        color: AppColors.primaryContainer,
        size: widget.size * 0.5,
      );
    }
    return Text(
      initials,
      style: TextStyle(
        color: AppColors.primaryContainer,
        fontSize: widget.size * 0.36,
        fontWeight: FontWeight.w900,
        fontFamily: 'Anybody',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ProfileRepository();
    final initials = _initials(profile.name);
    final photoPath = profile.photoPath;

    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Tooltip(
        message: 'Abrir perfil e configurações',
        child: Material(
          key: const ValueKey('profile-avatar'),
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              await Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const PerfilScreen()));
              if (mounted) setState(() {});
            },
            child: Container(
              width: widget.size,
              height: widget.size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryContainer.withValues(alpha: 0.28),
                    AppColors.surfaceContainerHigh,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: AppColors.primaryContainer.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
              child: ClipOval(
                child: _buildAvatarContent(photoPath, initials),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
