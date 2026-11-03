import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../repositories/goal_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../repositories/workout_repository.dart';
import '../../repositories/gym_repository.dart';
import '../../models/activity_modality.dart';
import '../../repositories/quick_activity_repository.dart';
import '../corrida_ativa/widgets/quick_activity_selector.dart';
import 'widgets/cloud_sync_section.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late bool _distanceGoalEnabled;
  late double _weeklyGoalKm;
  late int _weeklyTrainingDays;
  late String _userName;

  @override
  void initState() {
    super.initState();
    _loadValues();
  }

  void _loadValues() {
    _distanceGoalEnabled = GoalRepository().isDistanceGoalEnabled;
    _weeklyGoalKm = GoalRepository().weeklyGoalKm;
    _weeklyTrainingDays = GoalRepository().weeklyTrainingDays;
    _userName = ProfileRepository().name;
  }

  Future<void> _toggleDistanceGoal(bool enabled) async {
    await GoalRepository().setDistanceGoalEnabled(enabled);
    if (!mounted) return;
    setState(() {
      _distanceGoalEnabled = enabled;
    });
  }

  void _showEditGoalKmDialog() {
    final controller = TextEditingController(
      text: _weeklyGoalKm.toStringAsFixed(1),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Meta semanal de distância',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Defina a distância em km que deseja atingir semanalmente:',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(
                color: AppColors.primary,
                fontFamily: 'JetBrains Mono',
              ),
              decoration: const InputDecoration(
                suffixText: 'km',
                suffixStyle: TextStyle(color: AppColors.onSurfaceVariant),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide(color: AppColors.primaryContainer),
                ),
              ),
            ),
          ],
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
              final newGoal = double.tryParse(
                controller.text.replaceAll(',', '.'),
              );
              if (newGoal != null && newGoal > 0) {
                await GoalRepository().setWeeklyGoal(newGoal);
                setState(() {
                  _weeklyGoalKm = newGoal;
                });
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
            ),
            child: const Text('SALVAR'),
          ),
        ],
      ),
    );
  }

  void _showEditWeeklyTrainingDaysDialog() {
    var selected = _weeklyTrainingDays;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          title: const Text(
            'Meta semanal de treinos',
            style: TextStyle(
              color: AppColors.primary,
              fontFamily: 'Anybody',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quantos dias você vai treinar por semana?',
                style: TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var days = 1; days <= 7; days++)
                    ChoiceChip(
                      label: Text('$days'),
                      selected: selected == days,
                      onSelected: (_) => setDialogState(() => selected = days),
                      selectedColor: AppColors.primaryContainer,
                      backgroundColor: AppColors.surfaceContainer,
                      labelStyle: TextStyle(
                        color: selected == days
                            ? AppColors.onPrimaryFixed
                            : AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'JetBrains Mono',
                      ),
                      side: BorderSide(
                        color: selected == days
                            ? AppColors.primaryContainer
                            : AppColors.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '${7 - selected} dia(s) de descanso por semana. '
                'Se passar desse limite, a sequência da semana zera.',
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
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
                setState(() => _weeklyTrainingDays = selected);
                if (ctx.mounted) Navigator.pop(ctx);
                await GoalRepository().setWeeklyTrainingDays(selected);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryFixed,
              ),
              child: const Text('SALVAR'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditNameDialog() {
    final controller = TextEditingController(text: _userName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Editar Nome',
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
          ElevatedButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                await ProfileRepository().setName(newName);
                setState(() => _userName = newName);
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.onPrimaryFixed,
            ),
            child: const Text('SALVAR'),
          ),
        ],
      ),
    );
  }

  Future<void> _customizeQuickActivities() async {
    final currentShortcuts = await QuickActivityRepository().load();
    if (!mounted) return;

    final choice = await showModalBottomSheet<List<ActivityModality>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final pending = List<ActivityModality>.of(currentShortcuts);
        return StatefulBuilder(
          builder: (context, updateSheet) => SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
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
                  const SizedBox(height: 22),
                  const Text(
                    'Personalizar início rápido',
                    style: TextStyle(
                      fontFamily: 'Anybody',
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Escolha 3 atividades (${pending.length}/3). Elas aparecem como atalhos na aba Cardio.',
                    style: const TextStyle(color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 18),
                  ...QuickActivityRepository.available.map((modality) {
                    final selected = pending.contains(modality);
                    final order = selected
                        ? pending.indexOf(modality) + 1
                        : null;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: selected
                            ? AppColors.primaryContainer.withValues(alpha: 0.16)
                            : AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            updateSheet(() {
                              if (selected) {
                                pending.remove(modality);
                              } else {
                                if (pending.length >= 3) {
                                  pending.removeAt(0);
                                }
                                pending.add(modality);
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  quickActivityIcon(modality),
                                  color: selected
                                      ? AppColors.primaryContainer
                                      : AppColors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    quickActivityLabel(modality),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                if (order != null)
                                  Container(
                                    width: 26,
                                    height: 26,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$order',
                                      style: const TextStyle(
                                        color: AppColors.onPrimaryFixed,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: pending.length == 3
                          ? () => Navigator.of(sheetContext).pop(pending)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.onPrimaryFixed,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'SALVAR ATALHOS',
                        style: TextStyle(
                          fontFamily: 'Anybody',
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (choice != null && mounted) {
      await QuickActivityRepository().save(choice);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Atalhos de início rápido atualizados com sucesso!'),
          backgroundColor: AppColors.surfaceContainerHigh,
        ),
      );
    }
  }

  void _showResetProgressDialog() {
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
          'Isso apagará permanentemente todo o histórico de treinos, XP acumulado e nível. Esta ação não pode ser desfeita.\n\nDeseja continuar?',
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
              await WorkoutRepository().clearAllWorkouts();
              await ProfileRepository().setSelectedTitle(null);
              if (mounted) {
                setState(() => _loadValues());
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: Colors.redAccent,
                    content: Text(
                      'Toda a progressão e histórico de treinos foram resetados.',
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

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final workoutsCount = WorkoutRepository().workouts.length;
    final sheetsCount = GymRepository().sheets.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'CONFIGURAÇÕES',
          style: TextStyle(
            fontFamily: 'Anybody',
            fontWeight: FontWeight.w900,
            fontSize: 20,
            color: AppColors.primaryContainer,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          // 1. METAS E DASHBOARD
          _buildSectionHeader('METAS E DASHBOARD', Icons.flag_outlined),
          Material(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.calendar_month_outlined,
                    size: 20,
                    color: AppColors.primaryContainer,
                  ),
                  title: const Text(
                    'Meta semanal de treinos',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    '$_weeklyTrainingDays dias por semana • '
                    '${7 - _weeklyTrainingDays} de descanso',
                    style: const TextStyle(
                      color: AppColors.primaryContainer,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'JetBrains Mono',
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                  onTap: _showEditWeeklyTrainingDaysDialog,
                ),
                const Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: AppColors.surfaceContainerHigh,
                ),
                SwitchListTile(
                  title: const Text(
                    'Meta semanal de distância',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: const Text(
                    'Exibe a barra de progresso e meta em km na Dashboard',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  activeTrackColor: AppColors.primaryContainer,
                  value: _distanceGoalEnabled,
                  onChanged: _toggleDistanceGoal,
                ),
                if (_distanceGoalEnabled) ...[
                  const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: AppColors.surfaceContainerHigh,
                  ),
                  ListTile(
                    title: const Text(
                      'Distância da meta semanal',
                      style: TextStyle(color: AppColors.primary, fontSize: 15),
                    ),
                    subtitle: Text(
                      '${_weeklyGoalKm.toStringAsFixed(1)} km por semana',
                      style: const TextStyle(
                        color: AppColors.primaryContainer,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'JetBrains Mono',
                      ),
                    ),
                    trailing: const Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: AppColors.onSurfaceVariant,
                    ),
                    onTap: _showEditGoalKmDialog,
                  ),
                ],
              ],
            ),
          ),

          // 2. ATIVIDADES DE CARDIO
          _buildSectionHeader(
            'CARDIO E TREINOS',
            Icons.directions_run_outlined,
          ),
          Material(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              title: const Text(
                'Personalizar início rápido',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              subtitle: const Text(
                'Escolha os 3 atalhos de atividades que aparecem primeiro',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: AppColors.onSurfaceVariant,
              ),
              onTap: _customizeQuickActivities,
            ),
          ),

          // 3. ATLETA E PERFIL
          _buildSectionHeader('PERFIL DO ATLETA', Icons.person_outline),
          Material(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  title: const Text(
                    'Nome',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    _userName.isEmpty ? 'Não informado' : _userName,
                    style: const TextStyle(
                      color: AppColors.primaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                  onTap: _showEditNameDialog,
                ),
                const Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: AppColors.surfaceContainerHigh,
                ),
                ListTile(
                  title: const Text(
                    'Nível e Título',
                    style: TextStyle(color: AppColors.primary, fontSize: 15),
                  ),
                  subtitle: Text(
                    'Nível ${ProfileRepository().levelInfo.level} • ${(ProfileRepository().selectedTitle ?? ProfileRepository().levelInfo.title).toUpperCase()}',
                    style: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 4. CONTA E SINCRONIZAÇÃO
          _buildSectionHeader(
            'CONTA E SINCRONIZAÇÃO',
            Icons.cloud_sync_outlined,
          ),
          const CloudSyncSection(),
          const SizedBox(height: 24),

          // 5. ARMAZENAMENTO E DADOS
          _buildSectionHeader('DADOS E PRIVACIDADE', Icons.lock_outline),
          Material(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(
                    Icons.phone_android_outlined,
                    color: AppColors.primaryContainer,
                  ),
                  title: Text(
                    'Local por padrão',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    'Treinos, dietas e histórico ficam salvos neste dispositivo. '
                    'Se você ativar a sincronização, uma cópia também é enviada para o seu banco de dados na nuvem.',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: AppColors.surfaceContainerHigh,
                ),
                ListTile(
                  title: const Text(
                    'Resumo de dados armazenados',
                    style: TextStyle(color: AppColors.primary, fontSize: 15),
                  ),
                  subtitle: Text(
                    '$workoutsCount treinos concluídos • $sheetsCount fichas de academia',
                    style: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: AppColors.surfaceContainerHigh,
                ),
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever_outlined,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Resetar progresso',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: const Text(
                    'Apagar histórico de treinos e reiniciar pontuação de XP',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  onTap: _showResetProgressDialog,
                ),
              ],
            ),
          ),

          // 5. SOBRE
          _buildSectionHeader('SOBRE O APLICATIVO', Icons.info_outline),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stride Pro',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontFamily: 'Anybody',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Versão 1.0.0 • Sistema Completo de Treinamento, Cardio, Academia e Nutrição.',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
