import 'dart:convert';

import 'package:flutter/material.dart';

import 'model.dart';
import 'studio_raster_export.dart';

export 'studio_raster_export.dart' show validStudioOutput;

/// Moves through the existing bounded history, restoring only the final step.
String? jumpStudioHistory(History history, String current, int distance) {
  final available = distance < 0 ? history.past.length : history.future.length;
  if (distance == 0 || distance.abs() > available) return null;
  for (var i = 0; i < distance.abs(); i++) {
    current = (distance < 0 ? history.undo(current) : history.redo(current))!;
  }
  return current;
}

class StudioHistoryDialog extends StatelessWidget {
  const StudioHistoryDialog({
    super.key,
    required this.past,
    required this.future,
  });
  final List<String> past, future;
  String info(String snapshot) {
    try {
      final raw = jsonDecode(snapshot);
      if (raw is Map && raw['layers'] is List) {
        final layers = raw['layers'] as List;
        final w = raw['width'], h = raw['height'];
        return '${layers.length} layers · $w × $h';
      }
    } catch (_) {}
    return 'Project checkpoint';
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      titlePadding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
      title: Row(
        children: [
          const Expanded(
            child: Text(
              'Edit history',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: 'Close edit history',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      content: SizedBox(
        width: 420,
        height: (h * .54).clamp(72.0, 460.0).toDouble(),
        child: Column(
          children: [
            const ListTile(
              dense: true,
              leading: Icon(Icons.adjust),
              title: Text('Current edit'),
              subtitle: Text('History is kept for this editing session.'),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: past.length + future.length,
                itemBuilder: (ctx, index) {
                  final undo = index < past.length,
                      step = undo ? index + 1 : index - past.length + 1;
                  final stack = undo ? past : future;
                  return ListTile(
                    key: ValueKey('history-${undo ? 'undo' : 'redo'}-$step'),
                    leading: Icon(undo ? Icons.undo : Icons.redo),
                    title: Text(
                      '${undo ? 'Undo' : 'Redo'} $step ${step == 1 ? 'step' : 'steps'}',
                    ),
                    subtitle: Text(
                      info(stack[stack.length - step]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => Navigator.pop(ctx, undo ? -step : step),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StudioBatchRecipe {
  const StudioBatchRecipe({
    required this.formats,
    required this.width,
    required this.height,
    required this.quality,
    required this.transparent,
  });
  final Set<String> formats;
  final int width, height, quality;
  final bool transparent;
}

class StudioBatchDialog extends StatefulWidget {
  const StudioBatchDialog({
    super.key,
    required this.width,
    required this.height,
    required this.transparent,
    this.initialOutput,
    this.initialQuality = 95,
  });
  final int width, height;
  final bool transparent;
  final ({int width, int height})? initialOutput;
  final int initialQuality;
  @override
  State<StudioBatchDialog> createState() => _StudioBatchDialogState();
}

class _StudioBatchDialogState extends State<StudioBatchDialog> {
  final formats = <String>{'PNG', 'JPG'};
  double scale = 1;
  late double quality = widget.initialQuality.clamp(10, 100).toDouble();
  late var inheritedOutput = widget.initialOutput;
  late bool transparent = widget.transparent;
  @override
  Widget build(BuildContext context) {
    final w = inheritedOutput?.width ?? (widget.width * scale).round(),
        h = inheritedOutput?.height ?? (widget.height * scale).round();
    final valid = formats.every((format) => validStudioOutput(w, h, format: format));
    final limit = formats.map(studioOutputPixelLimit).fold(studioExportLargePixels, (a, b) => a < b ? a : b) ~/ 1000000;
    Widget strip(List<Widget> children) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.hardEdge,
      child: Row(
        children: [
          for (final child in children)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: child,
            ),
        ],
      ),
    );
    return AlertDialog(
      title: const Text('Batch export'),
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Save multiple image formats from this same design. No uploads.',
            ),
            const SizedBox(height: 10),
            strip([
              for (final kind in ['PNG', 'JPG', 'WEBP'])
                FilterChip(
                  key: ValueKey('batch-$kind'),
                  label: Text(kind),
                  selected: formats.contains(kind),
                  onSelected: (v) => setState(
                    () => v ? formats.add(kind) : formats.remove(kind),
                  ),
                ),
            ]),
            const Text('Output scale'),
            strip([
              for (final factor in [.5, 1.0, 2.0, 3.0, 4.0])
                ChoiceChip(
                  label: Text('${factor.toStringAsFixed(factor < 1 ? 1 : 0)}×'),
                  selected: inheritedOutput == null && scale == factor,
                  onSelected: (_) => setState(() { inheritedOutput = null; scale = factor; }),
                ),
            ]),
            if (inheritedOutput != null) const Text('Using size from Export'),
            Text(
              '$w × $h px',
              style: TextStyle(
                color: valid
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
              ),
            ),
            if (!valid)
              Text('Maximum $limit MP and 8,192 px per edge for selected formats. Choose PNG only for a larger export.'),
            if (formats.contains('JPG') || formats.contains('WEBP')) ...[
              Text('Quality · ${quality.round()}%'),
              Slider(
                min: 10,
                max: 100,
                value: quality,
                onChanged: (v) => setState(() => quality = v),
              ),
            ],
            if (formats.contains('PNG') || formats.contains('WEBP'))
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Keep transparency in PNG/WebP'),
                value: transparent,
                onChanged: (v) => setState(() => transparent = v),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: !valid || formats.isEmpty
              ? null
              : () => Navigator.pop(
                  context,
                  StudioBatchRecipe(
                    formats: Set.of(formats),
                    width: w,
                    height: h,
                    quality: quality.round(),
                    transparent: transparent,
                  ),
                ),
          child: Text(
            'Save ${formats.length} ${formats.length == 1 ? 'file' : 'files'}',
          ),
        ),
      ],
    );
  }
}
