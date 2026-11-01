import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/nutrition_goals.dart';
import '../../repositories/nutrition_repository.dart';
import '../../theme/app_theme.dart';
import 'widgets/body_measurement_dialog.dart';

class NutritionProfileEditor extends StatefulWidget {
  const NutritionProfileEditor({super.key});

  @override
  State<NutritionProfileEditor> createState() => _NutritionProfileEditorState();
}

class _NutritionProfileEditorState extends State<NutritionProfileEditor> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  late NutritionSex _sex;
  late NutritionGoal _goal;
  late NutritionActivity _activity;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile =
        NutritionRepository().profile ?? NutritionProfile.obsidianReference;
    _fields = {
      'age': TextEditingController(text: '${profile.age}'),
      'height': TextEditingController(text: '${profile.heightCm}'),
      'weight': TextEditingController(text: '${profile.weightKg}'),
      'strengthDays': TextEditingController(text: '${profile.strengthDays}'),
      'strengthMinutes': TextEditingController(
        text: '${profile.strengthMinutes}',
      ),
      'runDays': TextEditingController(text: '${profile.runDays}'),
      'runMinutes': TextEditingController(text: '${profile.runMinutes}'),
      'calories': TextEditingController(
        text: '${profile.customCalories ?? ''}',
      ),
      'water': TextEditingController(text: '${profile.customWaterMl ?? ''}'),
    };
    _sex = profile.sex;
    _goal = profile.goal;
    _activity = profile.activity;
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _decimal(String key) =>
      double.tryParse(_fields[key]!.text.trim().replaceAll(',', '.'));

  int _integer(String key) => int.parse(_fields[key]!.text.trim());

  Widget _number(
    String key,
    String label,
    double min,
    double max, {
    String? helper,
    bool optional = false,
  }) => TextFormField(
    controller: _fields[key],
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      isDense: true,
    ),
    validator: (raw) {
      if (optional && (raw == null || raw.trim().isEmpty)) return null;
      final number = _decimal(key);
      if (number == null ||
          !number.isFinite ||
          number < min ||
          number > max ||
          (key != 'height' &&
              key != 'weight' &&
              number != number.roundToDouble())) {
        return 'De ${min.toInt()} a ${max.toInt()}';
      }
      return null;
    },
  );

  Future<void> _registerMeasurement() async {
    final measurements = NutritionRepository().measurements;
    final latest = measurements.isEmpty ? null : measurements.first;
    final result = await showBodyMeasurementDialog(
      context,
      initial: latest,
      defaultWeightKg: _decimal('weight'),
      startToday: true,
    );
    if (result == null || !mounted) return;
    try {
      await NutritionRepository().saveMeasurement(result);
      if (mounted) setState(() {});
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível salvar as medidas: $error')),
      );
    }
  }

  Future<void> _editMeasurement(BodyMeasurement measurement) async {
    final result = await showBodyMeasurementDialog(
      context,
      initial: measurement,
      defaultWeightKg: _decimal('weight'),
      startToday: false,
    );
    if (result == null || !mounted) return;
    try {
      await NutritionRepository().saveMeasurement(result);
      if (mounted) setState(() {});
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível salvar as medidas: $error')),
      );
    }
  }

  Future<void> _deleteMeasurement(BodyMeasurement measurement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: const Text(
          'Excluir medição?',
          style: TextStyle(
            color: AppColors.primary,
            fontFamily: 'Anybody',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Excluir as medidas de ${measurement.day}?',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'EXCLUIR',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await NutritionRepository().deleteMeasurement(measurement.day);
    if (mounted) setState(() {});
  }

  String _measurementSummary(BodyMeasurement measurement) {
    final parts = measurement.tapeMeasures
        .where((entry) => entry.$2 != null)
        .map(
          (entry) =>
              '${entry.$1}: ${entry.$2!.toStringAsFixed(1).replaceAll('.', ',')} cm',
        )
        .toList();
    final note = measurement.note.trim();
    if (note.isEmpty) return parts.join(' · ');
    return '${parts.join(' · ')}${parts.isEmpty ? '' : ' · '}$note';
  }

  void _showMeasurementHistory() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final media = MediaQuery.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final history = NutritionRepository().measurements;

            String formatDate(String day) {
              final date = DateTime.tryParse(day);
              if (date == null) return day;
              return '${date.day.toString().padLeft(2, '0')}/'
                  '${date.month.toString().padLeft(2, '0')}/${date.year}';
            }

            return SizedBox(
              height: media.size.height * 0.82,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 4),
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant.withValues(
                            alpha: 0.4,
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'HISTÓRICO DE MEDIDAS',
                              style: TextStyle(
                                fontFamily: 'Anybody',
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.onSurfaceVariant,
                            ),
                            tooltip: 'Fechar',
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: history.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Nenhuma medição registrada ainda.',
                                  style: TextStyle(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                              itemCount: history.length,
                              itemBuilder: (_, index) {
                                final entry = history[index];
                                return Card(
                                  color: AppColors.surfaceContainer,
                                  child: ListTile(
                                    title: Text(
                                      '${formatDate(entry.day)} · '
                                      '${entry.weightKg.toStringAsFixed(1).replaceAll('.', ',')} kg',
                                    ),
                                    subtitle: Text(
                                      _measurementSummary(entry),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: () async {
                                      await _editMeasurement(entry);
                                      if (ctx.mounted) setSheetState(() {});
                                    },
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                          ),
                                          tooltip: 'Editar',
                                          onPressed: () async {
                                            await _editMeasurement(entry);
                                            if (ctx.mounted) {
                                              setSheetState(() {});
                                            }
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: Colors.redAccent,
                                          ),
                                          tooltip: 'Excluir',
                                          onPressed: () async {
                                            await _deleteMeasurement(entry);
                                            if (ctx.mounted) {
                                              setSheetState(() {});
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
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

  Widget _buildMeasurementCard() {
    final measurements = NutritionRepository().measurements;
    final latest = measurements.isEmpty ? null : measurements.first;
    final date = latest == null ? null : DateTime.tryParse(latest.day);
    final dateLabel = date == null
        ? latest?.day
        : '${date.day.toString().padLeft(2, '0')}/'
              '${date.month.toString().padLeft(2, '0')}/${date.year}';

    String recommendedText() {
      if (latest == null) {
        return 'Próxima medição recomendada: hoje (primeiro registro).';
      }
      final latestDate = DateTime.tryParse(latest.day);
      if (latestDate == null) {
        return 'Próxima medição recomendada: hoje.';
      }
      final next = latestDate.add(const Duration(days: 7));
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      if (!next.isAfter(today)) {
        return 'Próxima medição recomendada: hoje.';
      }
      final days = next.difference(today).inDays;
      return 'Próxima medição recomendada em $days dia(s): '
          '${next.day.toString().padLeft(2, '0')}/'
          '${next.month.toString().padLeft(2, '0')}/${next.year}.';
    }

    return Card(
      color: AppColors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.straighten_rounded,
                  color: AppColors.primaryContainer,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    latest == null
                        ? 'Nenhuma medida registrada'
                        : 'Última medição: $dateLabel',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            if (latest != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final measure in latest.tapeMeasures)
                    if (measure.$2 != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${measure.$1}: '
                          '${measure.$2!.toStringAsFixed(1).replaceAll('.', ',')} cm',
                          style: const TextStyle(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 11,
                            fontFamily: 'JetBrains Mono',
                          ),
                        ),
                      ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.event_repeat_rounded,
                  size: 14,
                  color: AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    recommendedText(),
                    style: const TextStyle(
                      color: AppColors.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: NutritionRepository().measurements.isEmpty
                        ? null
                        : _showMeasurementHistory,
                    icon: const Icon(Icons.history_rounded, size: 18),
                    label: const Text(
                      'HISTÓRICO',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryContainer,
                      side: BorderSide(
                        color: AppColors.primaryContainer.withValues(
                          alpha: 0.6,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _registerMeasurement,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(
                      latest == null ? 'REGISTRAR' : 'ATUALIZAR',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryContainer,
                      foregroundColor: AppColors.onPrimaryFixed,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final profile = NutritionProfile(
        age: _integer('age'),
        heightCm: _decimal('height')!,
        weightKg: _decimal('weight')!,
        sex: _sex,
        goal: _goal,
        activity: _activity,
        strengthDays: _integer('strengthDays'),
        strengthMinutes: _integer('strengthMinutes'),
        runDays: _integer('runDays'),
        runMinutes: _integer('runMinutes'),
        customCalories: _fields['calories']!.text.trim().isEmpty
            ? null
            : _integer('calories'),
        customWaterMl: _fields['water']!.text.trim().isEmpty
            ? null
            : _integer('water'),
      );
      await NutritionRepository().saveProfile(profile);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível salvar o perfil: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      title: const Text('Perfil e metas'),
      backgroundColor: AppColors.background,
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
        children: [
          if (NutritionRepository().profile == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Campos preenchidos com a referência do Obsidian (31 anos, 163 cm, 82 kg). Confira e salve para ativar as metas. A estimativa antiga de 80 kg não é uma pesagem atual.',
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Text('PERFIL', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _number('age', 'Idade (anos)', 16, 110)),
              const SizedBox(width: 8),
              Expanded(child: _number('height', 'Altura (cm)', 100, 250)),
            ],
          ),
          const SizedBox(height: 12),
          _number('weight', 'Peso atual (kg)', 25, 400),
          const SizedBox(height: 12),
          DropdownButtonFormField<NutritionSex>(
            borderRadius: BorderRadius.circular(20),
            menuMaxHeight: 340,
            initialValue: _sex,
            decoration: const InputDecoration(
              labelText: 'Sexo (fórmula de TMB)',
            ),
            items: NutritionSex.values
                .map(
                  (sex) => DropdownMenuItem(value: sex, child: Text(sex.label)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _sex = value);
            },
          ),
          const SizedBox(height: 18),
          const Text(
            'MEDIDAS COM FITA (CM)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Registre abdômen, cintura, bíceps, coxa e outras medidas para '
            'acompanhar sua evolução junto com o peso.',
            style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 10),
          _buildMeasurementCard(),
          const SizedBox(height: 18),
          const Text(
            'OBJETIVO E ATIVIDADE',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<NutritionGoal>(
            borderRadius: BorderRadius.circular(20),
            menuMaxHeight: 340,
            initialValue: _goal,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Objetivo'),
            items: NutritionGoal.values
                .map(
                  (goal) =>
                      DropdownMenuItem(value: goal, child: Text(goal.label)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _goal = value);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<NutritionActivity>(
            borderRadius: BorderRadius.circular(20),
            menuMaxHeight: 340,
            initialValue: _activity,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Nível de atividade total',
            ),
            items: NutritionActivity.values
                .map(
                  (activity) => DropdownMenuItem(
                    value: activity,
                    child: Text('${activity.label} · ×${activity.factor}'),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _activity = value);
            },
          ),
          const SizedBox(height: 10),
          const Text(
            'O fator de atividade já inclui os treinos. Não somamos os exercícios duas vezes. Ajuste o fator com base no conjunto da sua rotina.',
            style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 18),
          const Text(
            'ROTINA SEMANAL',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _number('strengthDays', 'Musculação (dias)', 0, 7),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _number('strengthMinutes', 'Min / sessão', 0, 300),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _number('runDays', 'Corrida (dias)', 0, 7)),
              const SizedBox(width: 8),
              Expanded(child: _number('runMinutes', 'Min / sessão', 0, 300)),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'AJUSTES OPCIONAIS',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _number(
            'calories',
            'Calorias manuais (kcal)',
            800,
            7000,
            optional: true,
            helper: 'Em branco: meta estimada pelo objetivo',
          ),
          const SizedBox(height: 12),
          _number(
            'water',
            'Água por dia (ml)',
            500,
            8000,
            optional: true,
            helper: 'Em branco: referência de 35 ml/kg',
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Salvando...' : 'Salvar perfil e recalcular'),
          ),
        ],
      ),
    ),
  );
}
