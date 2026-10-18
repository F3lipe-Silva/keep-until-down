import 'package:flutter/material.dart';

import '../../../models/activity_modality.dart';
import '../../../repositories/quick_activity_repository.dart';
import '../../../services/auth_service.dart';
import '../../../services/cloud_sync_service.dart';
import '../../../theme/app_theme.dart';

String quickActivityLabel(ActivityModality modality) => switch (modality) {
  ActivityModality.run => 'Corrida',
  ActivityModality.walk => 'Caminhada',
  ActivityModality.treadmill => 'Esteira',
  ActivityModality.stationaryBike => 'Bicicleta',
  ActivityModality.jumpRope => 'Pular Corda',
  ActivityModality.plank => 'Prancha',
  _ => modality.name,
};

IconData quickActivityIcon(ActivityModality modality) => switch (modality) {
  ActivityModality.run => Icons.directions_run,
  ActivityModality.walk => Icons.directions_walk,
  ActivityModality.treadmill => Icons.speed,
  ActivityModality.stationaryBike => Icons.directions_bike,
  ActivityModality.jumpRope => Icons.bolt,
  ActivityModality.plank => Icons.hourglass_bottom,
  _ => Icons.fitness_center,
};

bool quickActivityUsesTimeOnly(ActivityModality modality) =>
    modality != ActivityModality.run && modality != ActivityModality.walk;

class QuickActivitySelector extends StatefulWidget {
  const QuickActivitySelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ActivityModality selected;
  final ValueChanged<ActivityModality> onSelected;

  @override
  State<QuickActivitySelector> createState() => _QuickActivitySelectorState();
}

class _QuickActivitySelectorState extends State<QuickActivitySelector> {
  List<ActivityModality> _shortcuts = List.of(QuickActivityRepository.defaults);
  DateTime? _lastAppliedSync;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    AuthService().addListener(_load);
    CloudSyncService().addListener(_onSyncChange);
    _load();
  }

  void _onSyncChange() {
    final sync = CloudSyncService();
    if (sync.isSyncing ||
        sync.lastSyncAt == null ||
        sync.lastSyncAt == _lastAppliedSync) {
      return;
    }
    _lastAppliedSync = sync.lastSyncAt;
    _load();
  }

  @override
  void dispose() {
    _loadGeneration++;
    AuthService().removeListener(_load);
    CloudSyncService().removeListener(_onSyncChange);
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    final loaded = await QuickActivityRepository().load();
    if (!mounted || generation != _loadGeneration) return;
    setState(() => _shortcuts = loaded);
    if (!loaded.contains(widget.selected)) widget.onSelected(loaded.first);
  }

  Future<void> _edit() async {
    final choice = await showModalBottomSheet<List<ActivityModality>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final pending = List<ActivityModality>.of(_shortcuts);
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
                    'Escolha 3 atividades (${pending.length}/3). Elas aparecem na ordem escolhida.',
                    style: const TextStyle(color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      for (final modality in QuickActivityRepository.available)
                        FilterChip(
                          key: ValueKey('shortcut-choice-${modality.name}'),
                          avatar: Icon(
                            quickActivityIcon(modality),
                            size: 18,
                            color: pending.contains(modality)
                                ? AppColors.onPrimaryFixed
                                : AppColors.onSurfaceVariant,
                          ),
                          label: Text(
                            pending.contains(modality)
                                ? '${pending.indexOf(modality) + 1}. ${quickActivityLabel(modality)}'
                                : quickActivityLabel(modality),
                          ),
                          selected: pending.contains(modality),
                          selectedColor: AppColors.primaryContainer,
                          labelStyle: TextStyle(
                            color: pending.contains(modality)
                                ? AppColors.onPrimaryFixed
                                : AppColors.primary,
                          ),
                          onSelected: (enabled) => updateSheet(() {
                            if (enabled && pending.length < 3) {
                              pending.add(modality);
                            } else if (!enabled) {
                              pending.remove(modality);
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: pending.length == 3
                          ? () => Navigator.pop(sheetContext, List.of(pending))
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer,
                        foregroundColor: AppColors.onPrimaryFixed,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('SALVAR ATALHOS'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (choice == null || !mounted) return;
    ++_loadGeneration;
    await QuickActivityRepository().save(choice);
    if (!mounted) return;
    setState(() => _shortcuts = choice);
    if (!choice.contains(widget.selected)) widget.onSelected(choice.first);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _shortcuts.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _option(_shortcuts[i])),
                ],
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _edit,
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Editar atalhos'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(ActivityModality modality) {
    final selected = widget.selected == modality;
    return InkWell(
      key: ValueKey('quick-${modality.name}'),
      borderRadius: BorderRadius.circular(18),
      onTap: () => widget.onSelected(modality),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 3),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryContainer
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.primaryContainer
                : AppColors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          children: [
            Icon(
              quickActivityIcon(modality),
              size: 25,
              color: selected
                  ? AppColors.onPrimaryFixed
                  : AppColors.onSurfaceVariant,
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                quickActivityLabel(modality),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? AppColors.onPrimaryFixed
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
