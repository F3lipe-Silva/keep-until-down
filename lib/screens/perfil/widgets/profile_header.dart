import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../repositories/profile_repository.dart';
import '../../../services/appwrite_service.dart';
import '../../../services/auth_service.dart';
import '../../../services/cloud_sync_service.dart';
import '../../../theme/app_theme.dart';

class ProfileHeader extends StatefulWidget {
  const ProfileHeader({super.key});

  @override
  State<ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<ProfileHeader> {
  late String _name;
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _name = ProfileRepository().name;
  }

  String get _initials {
    final parts = _name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  String _formatXP(int value) {
    if (value < 1000) return value.toString();
    return '${(value / 1000).toStringAsFixed(1).replaceAll('.', ',')}k';
  }

  void _showEditNameDialog() {
    final controller = TextEditingController(text: _name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Editar nome',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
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
              borderSide: BorderSide(
                color: AppColors.outlineVariant.withValues(alpha: 0.3),
              ),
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
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          FilledButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isEmpty) return;
              await ProfileRepository().setName(newName);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                setState(() => _name = newName);
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
            ),
            child: const Text('SALVAR'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndSavePhoto(ImageSource source) async {
    final picker = ImagePicker();
    try {
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _uploadingPhoto = true);

      // Save locally to persistent app storage
      final appDir = await getApplicationDocumentsDirectory();
      final ext = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
      final filename = 'avatar_${DateTime.now().millisecondsSinceEpoch}$ext';
      final savedFile = File('${appDir.path}/$filename');
      await File(picked.path).copy(savedFile.path);

      await ProfileRepository().setPhotoPath(savedFile.path);

      // If connected to Appwrite, upload to user_avatars bucket
      final auth = AuthService();
      if (auth.isAuthenticated && !auth.isOfflineSession) {
        try {
          final storage = Storage(AppwriteService.client);
          final fileId = 'u_${auth.user?.id.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_') ?? 'avatar'}';
          try {
            await storage.deleteFile(bucketId: 'user_avatars', fileId: fileId);
          } catch (_) {}

          await storage.createFile(
            bucketId: 'user_avatars',
            fileId: fileId,
            file: InputFile.fromPath(path: savedFile.path, filename: filename),
          );
          final remoteUrl =
              '${AppwriteService.endpoint}/storage/buckets/user_avatars/files/$fileId/view?project=${AppwriteService.projectId}';
          await ProfileRepository().setPhotoPath(remoteUrl);
        } catch (e) {
          debugPrint('Upload avatar error: $e');
        }
      }

      CloudSyncService().scheduleSync();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Não foi possível carregar a imagem: $e'),
            backgroundColor: Colors.orangeAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _showPhotoOptionsSheet() {
    final currentPhoto = ProfileRepository().photoPath;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Foto de Perfil',
                style: TextStyle(
                  fontFamily: 'Anybody',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: AppColors.primaryContainer),
                title: const Text('Tirar foto',
                    style: TextStyle(color: AppColors.primary)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndSavePhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.primaryContainer),
                title: const Text('Escolher da galeria',
                    style: TextStyle(color: AppColors.primary)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndSavePhoto(ImageSource.gallery);
                },
              ),
              if (currentPhoto != null && currentPhoto.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.delete_outline,
                      color: Colors.redAccent),
                  title: const Text('Remover foto',
                      style: TextStyle(color: Colors.redAccent)),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await ProfileRepository().setPhotoPath(null);
                    CloudSyncService().scheduleSync();
                    if (mounted) setState(() {});
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarImage(String? photoPath) {
    if (_uploadingPhoto) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primaryContainer,
        ),
      );
    }
    if (photoPath != null && photoPath.isNotEmpty) {
      if (photoPath.startsWith('http://') || photoPath.startsWith('https://')) {
        return Image.network(
          photoPath,
          fit: BoxFit.cover,
          width: 68,
          height: 68,
          errorBuilder: (context, error, stackTrace) => _buildInitialsText(),
        );
      }
      final file = File(photoPath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          width: 68,
          height: 68,
          errorBuilder: (context, error, stackTrace) => _buildInitialsText(),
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
        width: 68,
        height: 68,
        errorBuilder: (context, error, stackTrace) => _buildInitialsText(),
      );
    }
    return _buildInitialsText();
  }

  Widget _buildInitialsText() {
    return _initials.isEmpty
        ? const Icon(
            Icons.person_outline,
            color: AppColors.primaryContainer,
            size: 30,
          )
        : Text(
            _initials,
            style: const TextStyle(
              color: AppColors.primaryContainer,
              fontFamily: 'Anybody',
              fontWeight: FontWeight.w900,
              fontSize: 26,
            ),
          );
  }

  @override
  Widget build(BuildContext context) {
    final levelInfo = ProfileRepository().levelInfo;
    final activeTitle = ProfileRepository().selectedTitle ?? levelInfo.title;
    final remainingXP = (levelInfo.nextLevelXP - levelInfo.currentLevelXP)
        .clamp(0, levelInfo.nextLevelXP);
    final photoPath = ProfileRepository().photoPath;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            AppColors.primaryContainer.withValues(alpha: 0.18),
            AppColors.surfaceContainerHigh,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.primaryContainer.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _showPhotoOptionsSheet,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryContainer.withValues(alpha: 0.35),
                            AppColors.surfaceContainer,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: AppColors.primaryContainer.withValues(alpha: 0.6),
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: _buildAvatarImage(photoPath),
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.background,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 13,
                          color: AppColors.onPrimaryFixed,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Anybody',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'NÍVEL ${levelInfo.level} • ${activeTitle.toUpperCase()}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Editar nome',
                onPressed: _showEditNameDialog,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surfaceContainer.withValues(
                    alpha: 0.7,
                  ),
                  foregroundColor: AppColors.primaryContainer,
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'PROGRESSO DO NÍVEL',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Text(
                '${_formatXP(levelInfo.currentLevelXP)} / ${_formatXP(levelInfo.nextLevelXP)} XP',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'JetBrains Mono',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: levelInfo.progress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: const AlwaysStoppedAnimation(
                AppColors.primaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Faltam ${_formatXP(remainingXP)} XP para o nível ${levelInfo.level + 1}',
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
