import 'package:flutter/material.dart';

import '../../models/nutrition_goals.dart';
import '../../repositories/nutrition_repository.dart';
import '../../theme/app_theme.dart';
import 'nutrition_profile_editor.dart';
import 'widgets/body_measurement_dialog.dart';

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
    margin: EdgeInsets.zero,
    color: AppColors.surfaceContainer,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          if (caption != null) ...[
            const SizedBox(height: 1),
            Text(
              caption,
              style: const TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _grid(List<(String, String, String?)> values) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: 8,
      runSpacing: 8,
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

  String _recommendedMeasurementText() {
    final measurements = _repository.measurements;
    if (measurements.isEmpty) {
      return 'Próxima medição recomendada: hoje (primeiro registro).';
    }
    final latestDate = DateTime.tryParse(measurements.first.day);
    if (latestDate == null) {
      return 'Próxima medição recomendada: hoje.';
    }
    final next = latestDate.add(const Duration(days: 7));
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    if (!next.isAfter(todayDate)) {
      return 'Próxima medição recomendada: hoje.';
    }
    final days = next.difference(todayDate).inDays;
    return 'Próxima medição recomendada em $days dia(s): '
        '${next.day.toString().padLeft(2, '0')}/'
        '${next.month.toString().padLeft(2, '0')}/${next.year}.';
  }

  String _measurementDetails(BodyMeasurement measurement) {
    final parts = measurement.tapeMeasures
        .where((entry) => entry.$2 != null)
        .map((entry) => '${entry.$1}: ${_decimal(entry.$2)} cm')
        .toList();
    final note = measurement.note.trim();
    if (note.isEmpty) return parts.join(' · ');
    return '${parts.join(' · ')}${parts.isEmpty ? '' : ' · '}$note';
  }

  Future<void> _editMeasurement([BodyMeasurement? existing]) async {
    final result = await showBodyMeasurementDialog(
      context,
      initial: existing,
      defaultWeightKg: _repository.profile?.weightKg,
    );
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
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton.icon(
              onPressed: _editProfile,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Editar'),
            ),
          ],
        ),
        Text(
          '${profile.age} anos · ${_decimal(profile.heightCm)} cm · ${_decimal(profile.weightKg)} kg · ${profile.goal.label}',
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${profile.activity.label} · ${profile.strengthDays}× musculação (${profile.strengthMinutes} min) · ${profile.runDays}× corrida (${profile.runMinutes} min)',
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 12),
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
        const SizedBox(height: 14),
        const Text(
          'Macronutrientes diários',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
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
          style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 11),
        ),
        const SizedBox(height: 16),
        const Text(
          'Hidratação · hoje',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          color: AppColors.surfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$water / ${targets.waterMl} ml',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (water / targets.waterMl).clamp(0, 1),
                    minHeight: 6,
                    backgroundColor: AppColors.surfaceContainerHigh,
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.primaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: water == 0 ? null : () => _changeWater(-250),
                      icon: const Icon(Icons.remove, size: 16),
                      label: const Text('250 ml'),
                    ),
                    FilledButton.icon(
                      onPressed: () => _changeWater(250),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('250 ml'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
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
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              const Icon(
                Icons.event_repeat_rounded,
                size: 16,
                color: AppColors.primaryContainer,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _recommendedMeasurementText(),
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (latest != null) ...[
          _grid([
            ('Peso registrado', '${_decimal(latest.weightKg)} kg', latest.day),
            for (final measure in latest.tapeMeasures)
              if (measure.$2 != null)
                (
                  measure.$1,
                  '${_decimal(measure.$2)} cm',
                  measure.$1 == 'Cintura'
                      ? 'Cintura / altura: ${(measure.$2! / profile.heightCm).toStringAsFixed(2)}'
                      : null,
                ),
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
        if (history.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text(
            'RASTREIO POR DATA',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryContainer,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
        ],
        for (final entry in history)
          Card(
            color: AppColors.surfaceContainer,
            child: ListTile(
              dense: true,
              title: Text('${entry.day} · ${_decimal(entry.weightKg)} kg'),
              subtitle: Text(
                _measurementDetails(entry),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine:
                  entry.note.isNotEmpty ||
                  _measurementDetails(entry).length > 48,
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
