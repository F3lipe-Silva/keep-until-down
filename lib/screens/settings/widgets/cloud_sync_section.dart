import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';

import '../../../services/auth_error.dart';
import '../../../services/auth_service.dart';
import '../../../services/cloud_sync_service.dart';
import '../../../services/app_data_service.dart';
import '../../../theme/app_theme.dart';

/// Optional account + cloud backup controls. The app keeps working entirely
/// offline; connecting an account only adds a synchronized copy in Appwrite.
class CloudSyncSection extends StatelessWidget {
  const CloudSyncSection({super.key});

  Future<void> _openAuthSheet(BuildContext context) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _CloudAuthSheet(),
    );
    if (result == null || !context.mounted) return;

    await AppDataService.reloadAll();
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (result.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Conta conectada. Seus dados serão sincronizados automaticamente.',
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: Colors.orangeAccent,
          content: Text('Conta conectada, mas a sincronização falhou: $result'),
        ),
      );
    }
  }

  Future<void> _syncNow(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await CloudSyncService().syncNow();
      if (!context.mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Sincronização concluída.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: Colors.orangeAccent,
          content: Text('Não foi possível sincronizar: $error'),
        ),
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Sair da conta?',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Seus dados continuam salvos neste dispositivo no modo local. '
          'Você pode entrar novamente quando quiser.',
          style: TextStyle(color: AppColors.onSurfaceVariant, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCELAR'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('SAIR'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    await AuthService().logout();
    await AppDataService.reloadAll();
    if (!context.mounted) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Sessão encerrada. O app está usando os dados locais.'),
      ),
    );
  }

  String _lastSyncLabel(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month às $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    final sync = CloudSyncService();

    return ListenableBuilder(
      listenable: Listenable.merge([auth, sync]),
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color:
                            (auth.isAuthenticated
                                    ? AppColors.primaryContainer
                                    : AppColors.onSurfaceVariant)
                                .withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        auth.isAuthenticated
                            ? Icons.cloud_done_outlined
                            : Icons.cloud_off_outlined,
                        color: auth.isAuthenticated
                            ? AppColors.primaryContainer
                            : AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auth.isAuthenticated
                                ? 'Sincronização ativa'
                                : 'Sincronização na nuvem',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            auth.isAuthenticated
                                ? 'Seus treinos também são salvos no banco de dados.'
                                : 'Opcional. Continue usando normalmente sem conta.',
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: AppColors.surfaceContainerHigh,
              ),
              if (!auth.isAuthenticated)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Entre com e-mail e senha para manter um backup e acessar seus dados em outros aparelhos. '
                        'O modo local continua funcionando sem login.',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _openAuthSheet(context),
                          icon: const Icon(Icons.login, size: 18),
                          label: const Text('ENTRAR OU CRIAR CONTA'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryContainer,
                            foregroundColor: AppColors.onPrimaryFixed,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                ListTile(
                  leading: const Icon(
                    Icons.account_circle_outlined,
                    color: AppColors.primaryContainer,
                  ),
                  title: Text(
                    auth.user?.name.isNotEmpty == true
                        ? auth.user!.name
                        : auth.user?.email ?? 'Conta conectada',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    auth.user?.email ?? '',
                    style: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (auth.isOfflineSession)
                  ListTile(
                    leading: const Icon(
                      Icons.wifi_off_outlined,
                      color: Colors.orangeAccent,
                    ),
                    title: const Text(
                      'Sessão offline',
                      style: TextStyle(
                        color: Colors.orangeAccent,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Conecte-se à internet para voltar a sincronizar.',
                      style: TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ListTile(
                  leading: Icon(
                    sync.isSyncing ? Icons.sync : Icons.cloud_upload_outlined,
                    color: AppColors.primaryContainer,
                  ),
                  title: Text(
                    sync.isSyncing ? 'Sincronizando...' : 'Sincronizar agora',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    sync.lastError != null
                        ? 'Falha: ${sync.lastError}'
                        : sync.lastSyncAt != null
                        ? 'Última sincronização: ${_lastSyncLabel(sync.lastSyncAt!)}'
                        : 'Aguardando a primeira sincronização',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: sync.lastError != null
                          ? Colors.orangeAccent
                          : AppColors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  trailing: sync.isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryContainer,
                          ),
                        )
                      : const Icon(
                          Icons.refresh,
                          color: AppColors.onSurfaceVariant,
                          size: 20,
                        ),
                  onTap: sync.isSyncing ? null : () => _syncNow(context),
                ),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.redAccent),
                  title: const Text(
                    'Sair da conta',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Voltar ao modo local sem apagar os dados do aparelho',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () => _logout(context),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CloudAuthSheet extends StatefulWidget {
  const _CloudAuthSheet();

  @override
  State<_CloudAuthSheet> createState() => _CloudAuthSheetState();
}

class _CloudAuthSheetState extends State<_CloudAuthSheet> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    if (!email.contains('@') || email.length < 5) {
      setState(() => _error = 'Informe um e-mail válido.');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'A senha precisa ter pelo menos 8 caracteres.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final auth = AuthService();
      if (_isRegister) {
        await auth.register(email: email, password: password, name: name);
      } else {
        await auth.login(email: email, password: password);
      }

      String? syncError;
      try {
        await CloudSyncService().syncNow();
      } catch (error) {
        syncError = error.toString();
      }

      if (!mounted) return;
      Navigator.pop(context, syncError ?? '');
    } on AppwriteException catch (error) {
      if (!mounted) return;
      setState(() => _error = friendlyAuthError(error));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Não foi possível acessar a conta agora. $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.cloud_sync_outlined,
                    color: AppColors.primaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isRegister ? 'Criar conta' : 'Entrar na conta',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontFamily: 'Anybody',
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'A sincronização é opcional e não substitui os dados locais.',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (_isRegister) ...[
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nome',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                style: const TextStyle(color: AppColors.primary),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'E-mail',
                prefixIcon: Icon(Icons.alternate_email),
              ),
              style: const TextStyle(color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Senha',
                helperText: 'Mínimo de 8 caracteres',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Mostrar senha' : 'Ocultar senha',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              style: const TextStyle(color: AppColors.primary),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: AppColors.onPrimaryFixed,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimaryFixed,
                        ),
                      )
                    : Text(
                        _isRegister ? 'CRIAR CONTA E SINCRONIZAR' : 'ENTRAR',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                        _isRegister = !_isRegister;
                        _error = null;
                      }),
                child: Text(
                  _isRegister
                      ? 'Já tenho conta. Entrar'
                      : 'Não tenho conta. Criar agora',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
