import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Lets the user type a duration (minutes) or a distance (km) instead of only
/// sliding. Returns `null` when cancelled.
Future<double?> showValueInputDialog(
  BuildContext context, {
  required String title,
  required double initialValue,
  required bool isDistance,
}) {
  return showDialog<double>(
    context: context,
    builder: (_) => _ValueInputDialog(
      title: title,
      initialValue: initialValue,
      isDistance: isDistance,
    ),
  );
}

class _ValueInputDialog extends StatefulWidget {
  const _ValueInputDialog({
    required this.title,
    required this.initialValue,
    required this.isDistance,
  });

  final String title;
  final double initialValue;
  final bool isDistance;

  @override
  State<_ValueInputDialog> createState() => _ValueInputDialogState();
}

class _ValueInputDialogState extends State<_ValueInputDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.isDistance
          ? widget.initialValue.toStringAsFixed(1)
          : widget.initialValue.toInt().toString(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final raw = _controller.text.replaceAll(',', '.').trim();
    final parsed = double.tryParse(raw);
    final min = widget.isDistance ? 0.5 : 1.0;
    final max = widget.isDistance ? 42.0 : 120.0;
    if (parsed == null || parsed < min || parsed > max) {
      setState(
        () => _error = widget.isDistance
            ? 'Informe um valor entre 0,5 e 42 km.'
            : 'Informe um valor entre 1 e 120 min.',
      );
      return;
    }
    Navigator.pop(context, parsed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        widget.title,
        style: const TextStyle(
          color: AppColors.primary,
          fontFamily: 'Anybody',
          fontWeight: FontWeight.bold,
          fontSize: 17,
        ),
      ),
      content: TextField(
        key: const ValueKey('value-input-field'),
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.numberWithOptions(
          decimal: widget.isDistance,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            widget.isDistance ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
          ),
        ],
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.primary,
          fontFamily: 'JetBrains Mono',
          fontWeight: FontWeight.bold,
          fontSize: 28,
        ),
        decoration: InputDecoration(
          suffixText: widget.isDistance ? 'km' : 'min',
          suffixStyle: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 13,
          ),
          errorText: _error,
          filled: true,
          fillColor: AppColors.surfaceContainer,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.outlineVariant),
          ),
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCELAR'),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryContainer,
            foregroundColor: AppColors.onPrimaryFixed,
          ),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
