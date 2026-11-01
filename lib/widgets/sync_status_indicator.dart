import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/cloud_sync_service.dart';
import '../screens/settings/settings_screen.dart';
import '../theme/app_theme.dart';

/// Interactive visual indicator of Appwrite cloud sync status.
///
/// Displays:
/// - Green cloud with checkmark when synced
/// - Animated spinning icon when sync is in progress
/// - Orange warning cloud if last sync had an error
/// - Outlined gray cloud when operating in local offline mode
///
/// Tapping the indicator opens an informative status sheet with manual sync trigger.
class SyncStatusIndicator extends StatefulWidget {
  const SyncStatusIndicator({super.key, this.size = 38});

  final double size;

  @override
  State<SyncStatusIndicator> createState() => _SyncStatusIndicatorState();
}

class _SyncStatusIndicatorState extends State<SyncStatusIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime time) {
    final local = time.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month às $hour:$minute';
  }

  void _showSyncDetailsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: Listenable.merge([AuthService(), CloudSyncService()]),
          builder: (ctx, _) {
            final auth = AuthService();
            final sync = CloudSyncService();
            final isAuth = auth.isAuthenticated && !auth.isOfflineSession;
            final isSyncing = sync.isSyncing;
            final hasError = sync.lastError != null;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSyncing
                                ? AppColors.primaryContainer.withValues(alpha: 0.2)
                                : isAuth
                                    ? Colors.greenAccent.withValues(alpha: 0.15)
                                    : AppColors.surfaceContainer,
                          ),
                          child: Icon(
                            isSyncing
                                ? Icons.sync
                                : isAuth
                                    ? Icons.cloud_done_rounded
                                    : Icons.cloud_outlined,
                            color: isSyncing
                                ? AppColors.primaryContainer
                                : isAuth
                                    ? Colors.greenAccent
                                    : AppColors.onSurfaceVariant,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isSyncing
                                    ? 'Sincronizando com a Nuvem...'
                                    : isAuth
                                        ? 'Nuvem Sincronizada'
                                        : 'Modo Local (Offline)',
                                style: const TextStyle(
                                  fontFamily: 'Anybody',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAuth
                                    ? (auth.user?.email ?? 'Conectado')
                                    : 'Treinos e perfil salvos neste aparelho',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.outlineVariant.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                hasError
                                    ? Icons.error_outline
                                    : Icons.access_time_rounded,
                                size: 16,
                                color: hasError
                                    ? Colors.orangeAccent
                                    : AppColors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  hasError
                                      ? 'Erro na sincronização'
                                      : sync.lastSyncAt != null
                                          ? 'Última sincronização: ${_formatTime(sync.lastSyncAt!)}'
                                          : 'Aguardando primeira sincronização',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: hasError
                                        ? Colors.orangeAccent
                                        : AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (hasError) ...[
                            const SizedBox(height: 6),
                            Text(
                              sync.lastError!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.orangeAccent,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        if (isAuth)
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: isSyncing
                                  ? null
                                  : () async {
                                      try {
                                        await CloudSyncService().syncNow();
                                        if (sheetContext.mounted) {
                                          ScaffoldMessenger.of(sheetContext)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                  'Sincronização concluída com sucesso!'),
                                              backgroundColor: Colors.green,
                                            ),
                                          );
                                        }
                                      } catch (err) {
                                        if (sheetContext.mounted) {
                                          ScaffoldMessenger.of(sheetContext)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                  'Erro ao sincronizar: $err'),
                                              backgroundColor:
                                                  Colors.orangeAccent,
                                            ),
                                          );
                                        }
                                      }
                                    },
                              icon: isSyncing
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.onPrimaryFixed,
                                      ),
                                    )
                                  : const Icon(Icons.sync, size: 18),
                              label: Text(
                                  isSyncing ? 'SINCRONIZANDO...' : 'SINCRONIZAR AGORA'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryContainer,
                                foregroundColor: AppColors.onPrimaryFixed,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.pop(sheetContext);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SettingsScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.cloud_upload_outlined,
                                  size: 18),
                              label: const Text('CONECTAR CONTA NA NUVEM'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryContainer,
                                foregroundColor: AppColors.onPrimaryFixed,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AuthService(), CloudSyncService()]),
      builder: (context, _) {
        final auth = AuthService();
        final sync = CloudSyncService();
        final isAuth = auth.isAuthenticated && !auth.isOfflineSession;
        final isSyncing = sync.isSyncing;
        final hasError = sync.lastError != null;

        if (isSyncing) {
          if (!_spinController.isAnimating) {
            _spinController.repeat();
          }
        } else {
          if (_spinController.isAnimating) {
            _spinController.stop();
            _spinController.reset();
          }
        }

        final Color iconColor;
        final IconData iconData;
        final String tooltip;

        if (isSyncing) {
          iconColor = AppColors.primaryContainer;
          iconData = Icons.sync_rounded;
          tooltip = 'Sincronizando com Appwrite...';
        } else if (hasError) {
          iconColor = Colors.orangeAccent;
          iconData = Icons.cloud_off_rounded;
          tooltip = 'Atenção na sincronização';
        } else if (isAuth) {
          iconColor = const Color(0xFF4ADE80); // Green accent
          iconData = Icons.cloud_done_rounded;
          tooltip = 'Dados sincronizados na nuvem';
        } else {
          iconColor = AppColors.onSurfaceVariant.withValues(alpha: 0.6);
          iconData = Icons.cloud_outlined;
          tooltip = 'Modo local (offline). Toque para conectar.';
        }

        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Tooltip(
            message: tooltip,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _showSyncDetailsSheet(context),
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isAuth && !hasError
                        ? const Color(0xFF10B981).withValues(alpha: 0.12)
                        : AppColors.surfaceContainer,
                    border: Border.all(
                      color: isAuth && !hasError
                          ? const Color(0xFF10B981).withValues(alpha: 0.4)
                          : AppColors.outlineVariant.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (isSyncing)
                        RotationTransition(
                          turns: _spinController,
                          child: Icon(
                            iconData,
                            color: iconColor,
                            size: widget.size * 0.52,
                          ),
                        )
                      else
                        Icon(
                          iconData,
                          color: iconColor,
                          size: widget.size * 0.52,
                        ),
                      if (isAuth && !isSyncing && !hasError)
                        Positioned(
                          right: 1,
                          bottom: 1,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF4ADE80),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
