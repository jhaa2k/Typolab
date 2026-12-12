import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Edits the displayed canvas scale, not the relative fit multiplier.
class ExactZoomDialog extends StatefulWidget {
  const ExactZoomDialog({super.key, required this.initialPercent});
  final double initialPercent;

  @override
  State<ExactZoomDialog> createState() => _ExactZoomDialogState();
}

class _ExactZoomDialogState extends State<ExactZoomDialog> {
  static const _min = 1, _max = 1000;
  late final int _initial;
  late final TextEditingController _input;

  int? get _percent => int.tryParse(_input.text);
  bool get _valid => _percent != null && _percent! >= _min && _percent! <= _max;

  @override
  void initState() {
    super.initState();
    _initial = widget.initialPercent.isFinite
        ? widget.initialPercent.round().clamp(_min, _max).toInt()
        : 100;
    _input = TextEditingController(text: _initial.toString());
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _nudge(int delta) {
    final next = ((_percent ?? _initial) + delta).clamp(_min, _max);
    final value = next.toString();
    setState(() {
      _input.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    });
  }

  void _apply() {
    if (_valid) Navigator.pop(context, _percent);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        key: const ValueKey('exact-zoom-popup'),
        width: 280,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: Text(
                        'Exact zoom',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close zoom',
                    icon: const Icon(Icons.close, size: 19),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Decrease zoom by 1%',
                    icon: const Icon(Icons.remove, size: 18),
                    onPressed: _percent == _min ? null : () => _nudge(-1),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('exact-zoom-percent'),
                      controller: _input,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Zoom',
                        suffixText: '%',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _apply(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    tooltip: 'Increase zoom by 1%',
                    icon: const Icon(Icons.add, size: 18),
                    onPressed: _percent == _max ? null : () => _nudge(1),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Semantics(
                  liveRegion: !_valid,
                  child: Text(
                    _valid ? '1–1000%' : 'Enter 1–1000%',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: _valid
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.error,
                    ),
                  ),
                ),
              ),
              FilledButton(
                onPressed: _valid ? _apply : null,
                child: const Text('Apply'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
