import 'package:flutter/material.dart';

import '../../../models/stretching_option.dart';
import '../../../theme/app_theme.dart';

/// Chips to pick which stretching blocks are included plus editable minute
/// fields. The values start from the modality defaults but can always be
/// typed by the user.
class StretchingEditor extends StatefulWidget {
  const StretchingEditor({
    super.key,
    required this.option,
    required this.initialMinutes,
    required this.finalMinutes,
    required this.onOptionChanged,
    required this.onInitialMinutesChanged,
    required this.onFinalMinutesChanged,
    this.minMinutes = 1,
    this.maxMinutes = 60,
  });

  final StretchingOption option;
  final int initialMinutes;
  final int finalMinutes;
  final ValueChanged<StretchingOption> onOptionChanged;
  final ValueChanged<int> onInitialMinutesChanged;
  final ValueChanged<int> onFinalMinutesChanged;
  final int minMinutes;
  final int maxMinutes;

  @override
  State<StretchingEditor> createState() => _StretchingEditorState();
}

class _StretchingEditorState extends State<StretchingEditor> {
  late final TextEditingController _initialController;
  late final TextEditingController _finalController;

  @override
  void initState() {
    super.initState();
    _initialController = TextEditingController(
      text: widget.initialMinutes.toString(),
    );
    _finalController = TextEditingController(
      text: widget.finalMinutes.toString(),
    );
  }

  @override
  void dispose() {
    _initialController.dispose();
    _finalController.dispose();
    super.dispose();
  }

  int _parseMinutes(TextEditingController controller, int fallback) {
    final parsed = int.tryParse(controller.text.trim());
    if (parsed == null) return fallback;
    return parsed.clamp(widget.minMinutes, widget.maxMinutes);
  }

  void _normalize(TextEditingController controller, int value) {
    final normalized = _parseMinutes(controller, value);
    controller.value = TextEditingValue(
      text: normalized.toString(),
      selection: TextSelection.collapsed(offset: normalized.toString().length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final both = widget.option.includesInitial && widget.option.includesFinal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _StretchingChip(
              label: 'Ambos',
              selected: widget.option == StretchingOption.both,
              onTap: () => widget.onOptionChanged(StretchingOption.both),
            ),
            _StretchingChip(
              label: 'Inicial',
              selected: widget.option == StretchingOption.onlyInitial,
              onTap: () => widget.onOptionChanged(StretchingOption.onlyInitial),
            ),
            _StretchingChip(
              label: 'Final',
              selected: widget.option == StretchingOption.onlyFinal,
              onTap: () => widget.onOptionChanged(StretchingOption.onlyFinal),
            ),
            _StretchingChip(
              label: 'Nenhum',
              selected: widget.option == StretchingOption.none,
              onTap: () => widget.onOptionChanged(StretchingOption.none),
            ),
          ],
        ),
        if (widget.option.includesInitial || widget.option.includesFinal) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.option.includesInitial)
                Expanded(
                  child: _MinutesField(
                    key: const ValueKey('initial-stretch-minutes'),
                    label: 'AQUECIMENTO',
                    controller: _initialController,
                    onChanged: (minutes) =>
                        widget.onInitialMinutesChanged(minutes),
                    onNormalize: () =>
                        _normalize(_initialController, widget.initialMinutes),
                  ),
                ),
              if (both) const SizedBox(width: 10),
              if (widget.option.includesFinal)
                Expanded(
                  child: _MinutesField(
                    key: const ValueKey('final-stretch-minutes'),
                    label: 'DESAQUECIMENTO',
                    controller: _finalController,
                    onChanged: (minutes) =>
                        widget.onFinalMinutesChanged(minutes),
                    onNormalize: () =>
                        _normalize(_finalController, widget.finalMinutes),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _StretchingChip extends StatelessWidget {
  const _StretchingChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      labelStyle: TextStyle(
        color: selected ? AppColors.onPrimaryFixed : AppColors.onSurfaceVariant,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _MinutesField extends StatelessWidget {
  const _MinutesField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    required this.onNormalize,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<int> onChanged;
  final VoidCallback onNormalize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 9,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.primary,
            fontFamily: 'JetBrains Mono',
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          decoration: InputDecoration(
            suffixText: 'min',
            suffixStyle: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 11,
            ),
            isDense: true,
            filled: true,
            fillColor: AppColors.surfaceContainer,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: AppColors.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: AppColors.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: AppColors.primaryContainer,
                width: 1.5,
              ),
            ),
          ),
          onChanged: (text) {
            final parsed = int.tryParse(text.trim());
            if (parsed == null) return;
            onChanged(parsed);
          },
          onEditingComplete: onNormalize,
          onSubmitted: (_) => onNormalize(),
          onTapOutside: (_) => onNormalize(),
        ),
      ],
    );
  }
}
