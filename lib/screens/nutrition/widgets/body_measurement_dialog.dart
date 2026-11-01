import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/nutrition.dart';
import '../../../models/nutrition_goals.dart';
import '../../../theme/app_theme.dart';

/// Abre o formulário de medidas corporais com fita métrica.
///
/// [initial] preenche os campos para edição. [startToday] força a data de hoje,
/// útil ao registrar uma nova medição a partir do perfil.
Future<BodyMeasurement?> showBodyMeasurementDialog(
  BuildContext context, {
  BodyMeasurement? initial,
  double? defaultWeightKg,
  bool startToday = false,
}) {
  return showDialog<BodyMeasurement>(
    context: context,
    builder: (context) => _BodyMeasurementDialog(
      initial: initial,
      defaultWeightKg: defaultWeightKg,
      startToday: startToday,
    ),
  );
}

class _BodyMeasurementDialog extends StatefulWidget {
  final BodyMeasurement? initial;
  final double? defaultWeightKg;
  final bool startToday;

  const _BodyMeasurementDialog({
    this.initial,
    this.defaultWeightKg,
    this.startToday = false,
  });

  @override
  State<_BodyMeasurementDialog> createState() => _BodyMeasurementDialogState();
}

class _BodyMeasurementDialogState extends State<_BodyMeasurementDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  late DateTime _day;

  static const _measureFields = <(String, String)>[
    ('abdomen', 'Abdômen (cm)'),
    ('waist', 'Cintura (cm)'),
    ('chest', 'Peito (cm)'),
    ('arm', 'Bíceps (cm)'),
    ('forearm', 'Antebraço (cm)'),
    ('thigh', 'Coxa (cm)'),
    ('calf', 'Panturrilha (cm)'),
    ('hip', 'Quadril (cm)'),
    ('shoulder', 'Ombro (cm)'),
    ('neck', 'Pescoço (cm)'),
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final weight = widget.startToday
        ? (widget.defaultWeightKg ?? initial?.weightKg)
        : (initial?.weightKg ?? widget.defaultWeightKg);
    _day = widget.startToday
        ? DateTime.now()
        : DateTime.tryParse(initial?.day ?? '') ?? DateTime.now();
    _fields = {
      'weight': TextEditingController(
        text: weight == null ? '' : _format(weight),
      ),
      for (final field in _measureFields)
        field.$1: TextEditingController(
          text: _format(_valueFor(initial, field.$1)),
        ),
      'note': TextEditingController(text: initial?.note ?? ''),
    };
  }

  static String _format(double? value) {
    if (value == null) return '';
    return value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
  }

  static double? _valueFor(BodyMeasurement? measurement, String key) {
    if (measurement == null) return null;
    return switch (key) {
      'abdomen' => measurement.abdomenCm,
      'waist' => measurement.waistCm,
      'chest' => measurement.chestCm,
      'arm' => measurement.armCm,
      'forearm' => measurement.forearmCm,
      'thigh' => measurement.thighCm,
      'calf' => measurement.calfCm,
      'hip' => measurement.hipCm,
      'shoulder' => measurement.shoulderCm,
      'neck' => measurement.neckCm,
      _ => null,
    };
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _parse(String key) =>
      double.tryParse(_fields[key]!.text.trim().replaceAll(',', '.'));

  Widget _measureField(String key, String label) {
    return TextFormField(
      controller: _fields[key],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: label,
        hintText: 'Ex.: 85,0',
        isDense: true,
      ),
      validator: (raw) {
        if (raw == null || raw.trim().isEmpty) return null;
        final number = _parse(key);
        if (number == null || !number.isFinite || number <= 0 || number > 300) {
          return 'Medida inválida';
        }
        return null;
      },
    );
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) {
      setState(() => _day = selected);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      BodyMeasurement(
        day: mealDateKey(_day),
        weightKg: _parse('weight')!,
        abdomenCm: _parse('abdomen'),
        waistCm: _parse('waist'),
        chestCm: _parse('chest'),
        armCm: _parse('arm'),
        forearmCm: _parse('forearm'),
        thighCm: _parse('thigh'),
        calfCm: _parse('calf'),
        hipCm: _parse('hip'),
        shoulderCm: _parse('shoulder'),
        neckCm: _parse('neck'),
        note: _fields['note']!.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(
            Icons.straighten_rounded,
            color: AppColors.primaryContainer,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.initial == null ? 'Registrar medidas' : 'Editar medidas',
              style: const TextStyle(
                color: AppColors.primary,
                fontFamily: 'Anybody',
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Use a fita métrica sem apertar a pele. Preencha apenas as '
                  'medidas que deseja acompanhar.',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.today_outlined, size: 18),
                  label: Text(
                    'Data: ${_day.day.toString().padLeft(2, '0')}/'
                    '${_day.month.toString().padLeft(2, '0')}/${_day.year}',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _fields['weight'],
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Peso atual (kg)',
                    hintText: 'Ex.: 82,0',
                    isDense: true,
                  ),
                  validator: (raw) {
                    final number = _parse('weight');
                    if (number == null ||
                        !number.isFinite ||
                        number < 25 ||
                        number > 400) {
                      return 'Informe um peso entre 25 e 400 kg';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                const Text(
                  'MEDIDAS COM FITA',
                  style: TextStyle(
                    color: AppColors.primaryContainer,
                    fontFamily: 'Anybody',
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final fieldWidth = (constraints.maxWidth - 8) / 2;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: [
                        for (final field in _measureFields)
                          SizedBox(
                            width: fieldWidth,
                            child: _measureField(field.$1, field.$2),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _fields['note'],
                  maxLength: 180,
                  decoration: const InputDecoration(
                    labelText: 'Observação',
                    hintText: 'Observações opcionais',
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'CANCELAR',
            style: TextStyle(color: AppColors.onSurfaceVariant),
          ),
        ),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.check, size: 18),
          label: const Text(
            'SALVAR',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryContainer,
            foregroundColor: AppColors.onPrimaryFixed,
          ),
        ),
      ],
    );
  }
}
