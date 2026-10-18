import 'package:flutter/material.dart';

import '../../models/nutrition.dart';
import '../../models/nutrition_goals.dart';
import '../../repositories/nutrition_repository.dart';
import '../../theme/app_theme.dart';
import 'nutrition_profile_editor.dart';

class NutritionGoalsView extends StatefulWidget {
  const NutritionGoalsView({super.key});

  @override
  State<NutritionGoalsView> createState() => _NutritionGoalsViewState();
}

class _NutritionGoalsViewState extends State<NutritionGoalsView> {
  final _repository = NutritionRepository();

  Future<void> _editProfile() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const NutritionProfileEditor()),
    );
    if (mounted && saved == true) setState(() {});
  }

  void _error(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Não foi possível salvar: $error')));
  }

  Future<void> _changeWater(int difference) async {
    try {
      final current = _repository.waterFor(DateTime.now());
      await _repository.setWater(
        DateTime.now(),
        (current + difference).clamp(0, 20000),
      );
      if (mounted) setState(() {});
    } catch (error) {
      _error(error);
    }
  }

  Widget _tile(String label, String value, {String? caption}) => Card(
    color: AppColors.surfaceContainer,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          if (caption != null)
            Text(
              caption,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
        ],
      ),
    ),
  );

  Widget _grid(List<(String, String, String?)> values) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final value in values)
          SizedBox(
            width: (constraints.maxWidth - 8) / 2,
            child: _tile(value.$1, value.$2, caption: value.$3),
          ),
      ],
    ),
  );

  String _decimal(double? value) =>
      value == null ? '—' : value.toStringAsFixed(1).replaceAll('.', ',');

  Future<void> _editMeasurement([BodyMeasurement? existing]) async {
    var day = DateTime.tryParse(existing?.day ?? '') ?? DateTime.now();
    final fields = <String, TextEditingController>{
      'weight': TextEditingController(
        text:
            existing?.weightKg.toString() ??
            _repository.profile?.weightKg.toString() ??
            '',
      ),
      'waist': TextEditingController(text: existing?.waistCm?.toString() ?? ''),
      'arm': TextEditingController(text: existing?.armCm?.toString() ?? ''),
      'thigh': TextEditingController(text: existing?.thighCm?.toString() ?? ''),
      'chest': TextEditingController(text: existing?.chestCm?.toString() ?? ''),
      'hip': TextEditingController(text: existing?.hipCm?.toString() ?? ''),
      'note': TextEditingController(text: existing?.note ?? ''),
    };
    final form = GlobalKey<FormState>();
    double? parse(String key) =>
        double.tryParse(fields[key]!.text.replaceAll(',', '.').trim());
    final result = await showDialog<BodyMeasurement>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            existing == null ? 'Registrar medidas' : 'Editar medidas',
          ),
          content: SizedBox(
            width: 370,
            child: SingleChildScrollView(
              child: Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final selected = await showDatePicker(
                          context: context,
                          initialDate: day,
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );
                        if (selected != null) update(() => day = selected);
                      },
                      icon: const Icon(Icons.today_outlined),
                      label: Text('Data: ${day.day}/${day.month}/${day.year}'),
                    ),
                    const SizedBox(height: 8),
                    for (final entry in [
                      ('weight', 'Peso (kg)', true),
                      ('waist', 'Cintura (cm)', false),
                      ('arm', 'Braço (cm)', false),
                      ('thigh', 'Coxa (cm)', false),
                      ('chest', 'Peito (cm)', false),
                      ('hip', 'Quadril (cm)', false),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextFormField(
                          controller: fields[entry.$1],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: entry.$2,
                            isDense: true,
                          ),
                          validator: (value) {
                            if (!entry.$3 &&
                                (value == null || value.trim().isEmpty)) {
                              return null;
                            }
                            final number = parse(entry.$1);
                            return number == null ||
                                    !number.isFinite ||
                                    number <= 0 ||
                                    number > (entry.$3 ? 400 : 300)
                                ? 'Confira esta medida'
                                : null;
                          },
                        ),
                      ),
                    TextFormField(
                      controller: fields['note'],
                      maxLength: 180,
                      decoration: const InputDecoration(
                        labelText: 'Observação',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (!form.currentState!.validate()) return;
                Navigator.pop(
                  dialogContext,
                  BodyMeasurement(
                    day: mealDateKey(day),
                    weightKg: parse('weight')!,
                    waistCm: parse('waist'),
                    armCm: parse('arm'),
                    thighCm: parse('thigh'),
                    chestCm: parse('chest'),
                    hipCm: parse('hip'),
                    note: fields['note']!.text.trim(),
                  ),
                );
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    for (final controller in fields.values) {
      controller.dispose();
    }
    if (result == null) return;
    try {
      await _repository.saveMeasurement(result);
      if (mounted) setState(() {});
    } catch (error) {
      _error(error);
    }
  }

  Future<void> _deleteMeasurement(BodyMeasurement measurement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir registro?'),
        content: Text('Excluir medidas de ${measurement.day}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteMeasurement(measurement.day);
      if (mounted) setState(() {});
    } catch (error) {
      _error(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _repository.profile;
    if (profile == null) {
      return Card(
        color: AppColors.surfaceContainer,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Icon(
                Icons.monitor_heart_outlined,
                size: 42,
                color: AppColors.primaryContainer,
              ),
              const SizedBox(height: 12),
              const Text(
                'Configure seu perfil nutricional',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
              ),
              const SizedBox(height: 8),
              const Text(
                'Idade, altura, peso, objetivo e rotina definem a estimativa inicial. Seus documentos estão disponíveis como referência editável.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _editProfile,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Criar perfil e metas'),
              ),
            ],
          ),
        ),
      );
    }
    final targets = NutritionTargets.fromProfile(profile);
    final water = _repository.waterFor(DateTime.now());
    final history = _repository.measurements;
    final latest = history.isEmpty ? null : history.first;
    final oldest = history.isEmpty ? null : history.last;
    final waist = latest?.waistCm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Perfil e objetivo',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton.icon(
              onPressed: _editProfile,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Editar'),
            ),
          ],
        ),
        Text(
          '${profile.age} anos · ${_decimal(profile.heightCm)} cm · ${_decimal(profile.weightKg)} kg · ${profile.goal.label}',
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 5),
        Text(
          '${profile.activity.label} · ${profile.strengthDays}× musculação (${profile.strengthMinutes} min) · ${profile.runDays}× corrida (${profile.runMinutes} min)',
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 18),
        _grid([
          (
            'TMB basal',
            '${targets.basalCalories.round()} kcal',
            'Mifflin–St Jeor',
          ),
          (
            'Gasto total',
            '${targets.dailyExpenditure.round()} kcal',
            'Fator ×${profile.activity.factor}',
          ),
          (
            'Meta diária',
            '${targets.calories} kcal',
            profile.customCalories == null
                ? profile.goal.label
                : 'Ajustada manualmente',
          ),
          (
            'IMC estimado',
            (profile.weightKg /
                    ((profile.heightCm / 100) * (profile.heightCm / 100)))
                .toStringAsFixed(1),
            'Peso / altura²',
          ),
        ]),
        const SizedBox(height: 12),
        const Text(
          'Macronutrientes diários',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _grid([
          ('Proteína', '${targets.proteinGrams} g', '2,1 g/kg'),
          ('Carboidratos', '${targets.carbsGrams} g', 'Calorias restantes'),
          ('Gorduras', '${targets.fatGrams} g', '1 g/kg'),
          ('Distribuição', '4 / 4 / 9', 'kcal por g: P / C / G'),
        ]),
        const SizedBox(height: 6),
        const Text(
          'Valores aproximados para planejar a dieta, não uma medição do seu metabolismo. A rotina já está incluída no fator de atividade; ajuste após acompanhar a evolução por algumas semanas.',
          style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
        ),
        const SizedBox(height: 23),
        const Text(
          'Hidratação · hoje',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 9),
        Card(
          color: AppColors.surfaceContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$water / ${targets.waterMl} ml',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: (water / targets.waterMl).clamp(0, 1),
                  minHeight: 9,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: water == 0 ? null : () => _changeWater(-250),
                      icon: const Icon(Icons.remove),
                      label: const Text('250 ml'),
                    ),
                    FilledButton.icon(
                      onPressed: () => _changeWater(250),
                      icon: const Icon(Icons.add),
                      label: const Text('250 ml'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Medidas corporais',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton.icon(
              onPressed: () => _editMeasurement(),
              icon: const Icon(Icons.add),
              label: const Text('Registrar'),
            ),
          ],
        ),
        if (latest != null) ...[
          _grid([
            ('Peso registrado', '${_decimal(latest.weightKg)} kg', latest.day),
            (
              'Cintura',
              '${_decimal(waist)} cm',
              waist == null
                  ? 'Não informada'
                  : 'Cintura / altura: ${(waist / profile.heightCm).toStringAsFixed(2)}',
            ),
            ('Braço', '${_decimal(latest.armCm)} cm', null),
            ('Coxa', '${_decimal(latest.thighCm)} cm', null),
          ]),
          if (oldest != null && oldest != latest)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Desde ${oldest.day}: ${latest.weightKg - oldest.weightKg >= 0 ? '+' : ''}${_decimal(latest.weightKg - oldest.weightKg)} kg${waist != null && oldest.waistCm != null ? ' · cintura ${waist - oldest.waistCm! >= 0 ? '+' : ''}${_decimal(waist - oldest.waistCm!)} cm' : ''}',
                style: const TextStyle(color: AppColors.onSurfaceVariant),
              ),
            ),
        ] else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Sem medições ainda. Registre peso e cintura semanalmente para acompanhar a tendência.',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
        for (final entry in history)
          Card(
            color: AppColors.surfaceContainer,
            child: ListTile(
              dense: true,
              title: Text('${entry.day} · ${_decimal(entry.weightKg)} kg'),
              subtitle: Text(
                'Cintura: ${_decimal(entry.waistCm)} cm · Braço: ${_decimal(entry.armCm)} cm${entry.note.isNotEmpty ? '\n${entry.note}' : ''}',
              ),
              isThreeLine: entry.note.isNotEmpty,
              onTap: () => _editMeasurement(entry),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Excluir medição',
                onPressed: () => _deleteMeasurement(entry),
              ),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
