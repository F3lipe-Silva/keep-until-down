import 'package:flutter/material.dart';

import '../../models/nutrition_goals.dart';
import '../../repositories/nutrition_repository.dart';
import '../../theme/app_theme.dart';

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
