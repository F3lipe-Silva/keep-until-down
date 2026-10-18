import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/shoe.dart';
import '../../repositories/shoe_repository.dart';
import '../../models/workout.dart';
import '../../repositories/workout_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../services/app_data_service.dart';
import '../../services/auth_service.dart';
import '../../services/cloud_sync_service.dart';
import '../planos_de_treino/details/workout_detail_screen.dart';
import '../dashboard/widgets/workout_calendar.dart';
import 'widgets/profile_header.dart';
import 'widgets/stats_bento.dart';
import 'widgets/progression_level.dart';
import 'widgets/achievements_gallery.dart';
import 'athlete_rank_tree_screen.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  bool _accountBusy = false;
  Workout? _best1kWorkout;
  double _best1kPace = double.infinity;

  Workout? _best5kWorkout;
  double _best5kPace = double.infinity;

  Workout? _best10kWorkout;
  double _best10kPace = double.infinity;

  Workout? _longestRunWorkout;
  double _longestRunDistance = 0.0;

  @override
  void initState() {
    super.initState();
    AuthService().addListener(_onAccountStateChanged);
    CloudSyncService().addListener(_onAccountStateChanged);
    _loadShoes();
  }

  @override
  void dispose() {
    AuthService().removeListener(_onAccountStateChanged);
    CloudSyncService().removeListener(_onAccountStateChanged);
    super.dispose();
  }

  void _onAccountStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadShoes() async {
    await ProfileRepository().load();
    await ShoeRepository().loadShoes();
    await WorkoutRepository().loadWorkouts();
    _calculateRecords();
    setState(() {});
  }

  Future<void> _reloadAllData() async {
    await AppDataService.reloadAll();
    _calculateRecords();
    if (mounted) setState(() {});
  }

  Future<void> _showAuthDialog({required bool createAccount}) async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    var obscurePassword = true;
    String? validationError;

    final credentials = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          title: Text(
            createAccount ? 'Criar conta' : 'Entrar na conta',
            style: const TextStyle(
              color: AppColors.primary,
              fontFamily: 'Anybody',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (createAccount) ...[
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nome',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'E-mail',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: 'Senha',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () => setDialogState(
                        () => obscurePassword = !obscurePassword,
                      ),
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                    ),
                  ),
                ),
                if (validationError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    validationError!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CANCELAR'),
            ),
            FilledButton(
              onPressed: () {
                final email = emailController.text.trim();
                final password = passwordController.text;
                if (!email.contains('@')) {
                  setDialogState(
                    () => validationError = 'Digite um e-mail válido.',
                  );
                  return;
                }
                if (password.length < 8) {
                  setDialogState(
                    () => validationError =
                        'A senha precisa ter pelo menos 8 caracteres.',
                  );
                  return;
                }
                Navigator.pop(dialogContext, {
                  'name': nameController.text.trim(),
                  'email': email,
                  'password': password,
                });
              },
              child: Text(createAccount ? 'CRIAR' : 'ENTRAR'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();

    if (credentials == null || !mounted) return;
    await _authenticate(credentials, createAccount: createAccount);
  }

  Future<void> _authenticate(
    Map<String, String> credentials, {
    required bool createAccount,
  }) async {
    setState(() => _accountBusy = true);
    try {
      if (createAccount) {
        await AuthService().register(
          name: credentials['name'],
          email: credentials['email']!,
          password: credentials['password']!,
        );
      } else {
        await AuthService().login(
          email: credentials['email']!,
          password: credentials['password']!,
        );
      }

      var synced = false;
      try {
        await CloudSyncService().syncNow();
        synced = true;
      } catch (_) {
        // Authentication succeeded. Local data remains safe and can retry later.
      }
      await _reloadAllData();

      if (mounted) {
        _showAccountMessage(
          synced
              ? 'Conta conectada e dados sincronizados.'
              : 'Conta conectada. Seus dados continuam salvos localmente e serão sincronizados quando a conexão voltar.',
        );
      }
    } on AppwriteException catch (error) {
      if (mounted) _showAccountMessage(_friendlyAuthError(error), error: true);
    } catch (_) {
      if (mounted) {
        _showAccountMessage(
          'Não foi possível acessar a conta agora. O modo local continua funcionando normalmente.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }

  Future<void> _syncAccountNow() async {
    if (_accountBusy) return;
    setState(() => _accountBusy = true);
    try {
      final online = await AuthService().refreshSession();
      if (!online || !AuthService().isAuthenticated) {
        await _reloadAllData();
        if (mounted) {
          _showAccountMessage(
            'Sem conexão com a conta agora. Você pode continuar usando o app offline.',
            error: true,
          );
        }
        return;
      }

      await CloudSyncService().syncNow();
      await _reloadAllData();
      if (mounted) _showAccountMessage('Sincronização concluída.');
    } catch (_) {
      if (mounted) {
        _showAccountMessage(
          'A sincronização não terminou, mas seus dados locais estão preservados.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }

  Future<void> _logoutAccount() async {
    if (_accountBusy) return;
    setState(() => _accountBusy = true);
    try {
      if (!AuthService().isOfflineSession) {
        try {
          await CloudSyncService().syncNow();
        } catch (_) {}
      }
      await AuthService().logout();
      await _reloadAllData();
      if (mounted) {
        _showAccountMessage('Você saiu da conta. O modo local está ativo.');
      }
    } catch (_) {
      if (mounted) {
        _showAccountMessage(
          'Não foi possível sair da conta agora. Tente novamente quando houver conexão.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }

  String _friendlyAuthError(AppwriteException error) {
    if (error.code == 401) return 'E-mail ou senha incorretos.';
    if (error.code == 409) return 'Já existe uma conta com esse e-mail.';
    if (error.code == 429) {
      return 'Muitas tentativas. Aguarde um pouco e tente novamente.';
    }
    return error.message?.trim().isNotEmpty == true
        ? error.message!
        : 'Não foi possível acessar a conta agora.';
  }

  void _showAccountMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error
            ? Colors.redAccent
            : AppColors.surfaceContainerHigh,
      ),
    );
  }

  String _lastSyncLabel(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month às $hour:$minute';
  }

  Widget _buildAccountSyncSection() {
    final auth = AuthService();
    final sync = CloudSyncService();
    final user = auth.user;
    final loggedIn = user != null;

    String status;
    IconData statusIcon;
    if (!loggedIn) {
      status =
          'Seus dados ficam neste aparelho. Entre somente se quiser sincronizar entre sessões e dispositivos.';
      statusIcon = Icons.cloud_off_outlined;
    } else if (auth.isOfflineSession) {
      status =
          'Conta disponível offline. Continue treinando normalmente; a sincronização será retomada quando a internet voltar.';
      statusIcon = Icons.cloud_off_outlined;
    } else if (sync.isSyncing) {
      status = 'Sincronizando seus dados...';
      statusIcon = Icons.sync;
    } else if (sync.lastError != null) {
      status =
          'A última sincronização não terminou. Os dados permanecem salvos neste aparelho.';
      statusIcon = Icons.cloud_off_outlined;
    } else if (sync.lastSyncAt != null) {
      status = 'Última sincronização: ${_lastSyncLabel(sync.lastSyncAt!)}.';
      statusIcon = Icons.cloud_done_outlined;
    } else {
      status =
          'Conta conectada. Toque em sincronizar para enviar os dados locais para a nuvem.';
      statusIcon = Icons.cloud_queue_outlined;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CONTA E SINCRONIZAÇÃO',
          style: TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: loggedIn
                  ? AppColors.primaryContainer.withValues(alpha: 0.3)
                  : AppColors.outlineVariant.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(statusIcon, color: AppColors.primaryContainer),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loggedIn
                              ? (user.name.trim().isNotEmpty
                                    ? user.name
                                    : user.email)
                              : 'Modo local',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        if (loggedIn &&
                            user.email.isNotEmpty &&
                            user.name.trim().isNotEmpty)
                          Text(
                            user.email,
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      loggedIn ? 'CONTA' : 'LOCAL',
                      style: const TextStyle(
                        color: AppColors.primaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                status,
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              if (_accountBusy || sync.isSyncing)
                const LinearProgressIndicator(minHeight: 3)
              else if (!loggedIn)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showAuthDialog(createAccount: false),
                        icon: const Icon(Icons.login, size: 18),
                        label: const Text('ENTRAR'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _showAuthDialog(createAccount: true),
                        icon: const Icon(Icons.person_add_alt_1, size: 18),
                        label: const Text('CRIAR CONTA'),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _syncAccountNow,
                        icon: const Icon(Icons.sync, size: 18),
                        label: const Text('SINCRONIZAR'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: _logoutAccount,
                      child: const Text('SAIR'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddShoeDialog() {
    final brandController = TextEditingController();
    final modelController = TextEditingController();
    final limitController = TextEditingController(text: '800');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Cadastrar Novo Tênis',
          style: TextStyle(color: AppColors.primary, fontFamily: 'Anybody'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: brandController,
              decoration: const InputDecoration(
                labelText: 'Marca',
                labelStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.primaryContainer),
                ),
              ),
              style: const TextStyle(color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: modelController,
              decoration: const InputDecoration(
                labelText: 'Modelo',
                labelStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.primaryContainer),
                ),
              ),
              style: const TextStyle(color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: limitController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Vida Útil Estimada (km)',
                labelStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.primaryContainer),
                ),
              ),
              style: const TextStyle(
                color: AppColors.primary,
                fontFamily: 'JetBrains Mono',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () async {
              final brand = brandController.text.trim();
              final model = modelController.text.trim();
              final limit = double.tryParse(limitController.text) ?? 800.0;

              if (brand.isNotEmpty && model.isNotEmpty) {
                final shoe = Shoe(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  brand: brand,
                  name: model,
                  maxMileageKm: limit,
                  mileageKm: 0.0,
                );
                await ShoeRepository().addShoe(shoe);
                if (context.mounted) {
                  Navigator.of(context).pop();
                  _loadShoes();
                }
              }
            },
            child: const Text(
              'ADICIONAR',
              style: TextStyle(color: AppColors.primaryContainer),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShoesSection() {
    final shoes = ShoeRepository().shoes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'MEUS TÊNIS',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add, color: AppColors.primaryContainer),
              onPressed: _showAddShoeDialog,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (shoes.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.2),
              ),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.directions_run_outlined,
                  color: AppColors.outlineVariant,
                  size: 36,
                ),
                SizedBox(height: 12),
                Text(
                  'Nenhum tênis cadastrado',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Adicione seus tênis para monitorar a quilometragem e evitar lesões.',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: shoes.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final shoe = shoes[index];
              final progress = (shoe.mileageKm / shoe.maxMileageKm).clamp(
                0.0,
                1.0,
              );
              final isCloseToLimit = progress >= 0.9;

              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: shoe.isActive
                        ? AppColors.primaryContainer.withValues(alpha: 0.4)
                        : AppColors.outlineVariant.withValues(alpha: 0.15),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${shoe.brand} ${shoe.name}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${shoe.mileageKm.toStringAsFixed(1)} km rodados de ${shoe.maxMileageKm.toStringAsFixed(0)} km',
                                style: const TextStyle(
                                  fontFamily: 'JetBrains Mono',
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Active Badge/Button
                        if (shoe.isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.primaryContainer,
                                width: 1,
                              ),
                            ),
                            child: const Text(
                              'ATIVO',
                              style: TextStyle(
                                color: AppColors.primaryContainer,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else
                          TextButton(
                            onPressed: () async {
                              await ShoeRepository().setActiveShoe(shoe.id);
                              _loadShoes();
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'ATIVAR',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () async {
                            await ShoeRepository().removeShoe(shoe.id);
                            _loadShoes();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: AppColors.outlineVariant.withValues(
                          alpha: 0.2,
                        ),
                        color: isCloseToLimit
                            ? Colors.orangeAccent
                            : AppColors.primaryContainer,
                      ),
                    ),
                    if (isCloseToLimit) ...[
                      const SizedBox(height: 6),
                      const Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.orangeAccent,
                            size: 14,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Atenção: Tênis próximo do limite recomendado de uso!',
                            style: TextStyle(
                              color: Colors.orangeAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  void _calculateRecords() {
    final workouts = WorkoutRepository().workouts;

    _best1kWorkout = null;
    _best1kPace = double.infinity;

    _best5kWorkout = null;
    _best5kPace = double.infinity;

    _best10kWorkout = null;
    _best10kPace = double.infinity;

    _longestRunWorkout = null;
    _longestRunDistance = 0.0;

    for (final w in workouts) {
      final double dist = w.distance ?? 0.0;

      // 1. Longest run
      if (dist > _longestRunDistance) {
        _longestRunDistance = dist;
        _longestRunWorkout = w;
      }

      // 2. Best 1K (from splits)
      for (int i = 0; i < w.splits.length; i++) {
        final double splitPace = w.splits[i];
        final double splitDist = (i == w.splits.length - 1) ? dist - i : 1.0;
        if (splitDist > 0.95 && splitPace > 10.0) {
          if (splitPace < _best1kPace) {
            _best1kPace = splitPace;
            _best1kWorkout = w;
          }
        }
      }

      // 3. Best 5K
      if (dist >= 5.0 && w.totalSeconds > 10) {
        final double avgPace = w.totalSeconds / dist;
        if (avgPace < _best5kPace) {
          _best5kPace = avgPace;
          _best5kWorkout = w;
        }
      }

      // 4. Best 10K
      if (dist >= 10.0 && w.totalSeconds > 10) {
        final double avgPace = w.totalSeconds / dist;
        if (avgPace < _best10kPace) {
          _best10kPace = avgPace;
          _best10kWorkout = w;
        }
      }
    }
  }

  String _formatPace(double paceDecimal) {
    if (paceDecimal.isInfinite || paceDecimal.isNaN || paceDecimal < 0.1) {
      return '--:--';
    }
    final minutes = paceDecimal ~/ 60;
    final seconds = (paceDecimal % 60).round();
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatRecordDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    return '$day/$month/$year';
  }

  Widget _buildRecordsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Text(
              'RECORDES PESSOAIS',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            SizedBox(width: 8),
            Icon(
              Icons.emoji_events_outlined,
              color: AppColors.primaryContainer,
              size: 18,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildRecordCard(
                title: 'Melhor 1K',
                value: _best1kWorkout != null
                    ? '${_formatPace(_best1kPace)} /km'
                    : '--:--',
                workout: _best1kWorkout,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildRecordCard(
                title: 'Melhor 5K',
                value: _best5kWorkout != null
                    ? '${_formatPace(_best5kPace)} /km'
                    : '--:--',
                workout: _best5kWorkout,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildRecordCard(
                title: 'Melhor 10K',
                value: _best10kWorkout != null
                    ? '${_formatPace(_best10kPace)} /km'
                    : '--:--',
                workout: _best10kWorkout,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildRecordCard(
                title: 'Maior Corrida',
                value: _longestRunWorkout != null
                    ? '${_longestRunDistance.toStringAsFixed(2)} km'
                    : '0.00 km',
                workout: _longestRunWorkout,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecordCard({
    required String title,
    required String value,
    required Workout? workout,
  }) {
    final hasRecord = workout != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.15),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: hasRecord
              ? () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          WorkoutDetailScreen(workout: workout),
                    ),
                  );
                }
              : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    color: hasRecord
                        ? AppColors.primaryContainer
                        : AppColors.onSurfaceVariant,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasRecord ? _formatRecordDate(workout.date) : 'Sem registro',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRankTreeCard(BuildContext context) {
    final activeTitle =
        ProfileRepository().selectedTitle ??
        ProfileRepository().levelInfo.title;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [
            AppColors.primaryContainer.withValues(alpha: 0.15),
            AppColors.surfaceContainerHigh,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: AppColors.primaryContainer.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryContainer.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            Navigator.of(context)
                .push(
                  MaterialPageRoute(
                    builder: (context) => const AthleteRankTreeScreen(),
                  ),
                )
                .then((_) {
                  if (mounted) {
                    setState(() {});
                  }
                });
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.hub_outlined,
                    color: AppColors.primaryContainer,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ÁRVORE DE RANKS',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontFamily: 'Anybody',
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Classe Ativa: ${activeTitle.toUpperCase()}',
                        style: const TextStyle(
                          color: AppColors.primaryContainer,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Toque para visualizar e ramificar suas especializações.',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: AppColors.onSurfaceVariant,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showResetProgressDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.redAccent,
              size: 28,
            ),
            SizedBox(width: 8),
            Text(
              'Resetar Progresso?',
              style: TextStyle(
                color: AppColors.primary,
                fontFamily: 'Anybody',
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: const Text(
          'Isso apagará permanentemente todo o seu histórico de treinos, XP acumulado, nível e títulos conquistados na árvore de ranks. Esta ação não pode ser desfeita.\n\nDeseja continuar?',
          style: TextStyle(
            color: AppColors.onSurface,
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);

              // 1. Clear workouts in repository
              await WorkoutRepository().clearAllWorkouts();

              // 2. Clear selected title in ProfileRepository
              await ProfileRepository().setSelectedTitle(null);

              // 3. Reload everything
              await _loadShoes();

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: Colors.redAccent,
                    content: Text(
                      'Toda a sua progressão e histórico de treinos foram resetados.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'RESETAR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final workouts = WorkoutRepository().workouts;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'STRIDE_PRO',
          style: TextStyle(
            fontFamily: 'Anybody',
            fontWeight: FontWeight.w900,
            fontSize: 24,
            color: AppColors.primaryContainer,
            fontStyle: FontStyle.italic,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.redAccent),
            tooltip: 'Resetar Progresso',
            onPressed: () => _showResetProgressDialog(context),
          ),
          IconButton(icon: const Icon(Icons.notifications), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const ProfileHeader(),
            const SizedBox(height: 24),
            _buildAccountSyncSection(),
            const SizedBox(height: 24),
            const StatsBento(),
            const SizedBox(height: 24),
            const ProgressionLevel(),
            const SizedBox(height: 24),
            _buildRankTreeCard(context),
            const SizedBox(height: 24),
            _buildShoesSection(),
            const SizedBox(height: 24),
            _buildRecordsSection(),
            const SizedBox(height: 24),
            const AchievementsGallery(),
            const SizedBox(height: 24),
            WorkoutCalendar(workouts: workouts),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
