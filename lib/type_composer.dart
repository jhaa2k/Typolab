import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'model.dart';
import 'renderer.dart';
import 'studio_preview_dialog.dart';

enum TypeLayout {
  stack('Stack', Icons.view_headline),
  steps('Steps', Icons.stairs_outlined),
  split('Split', Icons.compare_arrows),
  spotlight('Spotlight', Icons.center_focus_strong_outlined);

  const TypeLayout(this.label, this.icon);
  final String label;
  final IconData icon;
}

typedef TypeComposition = ({
  List<String> pieces,
  TypeLayout layout,
  double gap,
  double emphasis,
  double inset,
  int? highlight,
  bool group,
  bool hideSource,
});

const maxTypePieces = 16;
const maxTypeInput = 600;

List<String> typePieces(String input, {required bool words}) => input
    .split(words
        ? RegExp(r'\s+', unicode: true)
        : RegExp(r'\r\n|[\r\n\u2028\u2029]'))
    .map((piece) => piece.trim())
    .where((piece) => piece.isNotEmpty)
    .toList();

/// Positions regular editable text layers using their actual renderer bounds.
List<Layer> composeType(
  Project project,
  Layer source,
  TypeComposition spec,
  String Function() uid,
) {
  if (source.type != 'text' ||
      source.locked ||
      spec.pieces.length < 2 ||
      spec.pieces.length > maxTypePieces ||
      spec.pieces.length + project.layers.length > 200 ||
      spec.pieces.join('\n').length > 3000 ||
      spec.pieces.join('\n').characters.length > maxTypeInput ||
      spec.pieces.any((s) => s.trim().isEmpty) ||
      !spec.gap.isFinite ||
      !spec.emphasis.isFinite ||
      !spec.inset.isFinite) {
    throw const FormatException(
        'Enter 2–16 pieces of text within the layer limit.');
  }

  final group = spec.group ? uid() : '';
  final gap = source.size * spec.gap.clamp(0, .7);
  final projectWidth = project.width.toDouble();
  final projectHeight = project.height.toDouble();
  final engine = StudioRenderer(project, const {});
  final result = <Layer>[];
  final local = <Rect>[];
  for (var i = 0; i < spec.pieces.length; i++) {
    final piece = spec.pieces[i];
    final layer = Layer.fromJson(source.toJson())
      ..id = uid()
      ..name = 'Type · ${i + 1}'
      ..text = piece
      ..group = group
      ..visible = true
      ..locked = false
      ..size = (source.size * (i == 0 ? spec.emphasis.clamp(1, 2.5) : 1))
          .clamp(8, 600)
          .toDouble()
      ..rotation = 0
      ..tiltX = 0
      ..tiltY = 0
      ..flipX = false
      ..flipY = false
      ..curve = 0;
    for (final k in [
      'richRuns',
      'richSource',
      'skewX',
      'stretchX',
      'stretchY',
      'perspectiveQuad',
      'warpStyle',
      'textPathEnabled',
      'textFrameMode',
      'curveMode',
    ]) {
      layer.extra.remove(k);
    }
    layer.extra['box'] = 'Auto width';
    if (i == 0 && spec.highlight != null) {
      layer
        ..fill = spec.highlight!
        ..gradient = false;
      layer.extra.remove('texture');
      layer.extra.remove('materialType');
      layer.extra.remove('fillPattern');
      layer.extra.remove('freeformPoints');
    }
    result.add(layer);
    local.add(engine.bounds(layer));
  }

  final widest = local.map((b) => b.width).reduce(math.max);
  final layoutWidth = switch (spec.layout) {
    TypeLayout.stack || TypeLayout.spotlight => widest,
    TypeLayout.steps => widest + 2 * source.size,
    TypeLayout.split => widest + 3 * source.size,
  };
  final offsets = <Offset>[];
  var y = 0.0;
  for (var i = 0; i < local.length; i++) {
    final b = local[i];
    final left = switch (spec.layout) {
      TypeLayout.stack => 0.0,
      TypeLayout.steps => (layoutWidth - widest) * i / (local.length - 1),
      TypeLayout.split => i.isEven ? 0.0 : layoutWidth - b.width,
      TypeLayout.spotlight => (layoutWidth - b.width) / 2,
    };
    offsets.add(Offset(left - b.left, y - b.top));
    y += b.height + (i == local.length - 1 ? 0 : gap);
  }

  final margin = spec.inset.clamp(.04, .28) * 2;
  final scale = math.min(
    1.0,
    math.min(
      projectWidth * (1 - margin) / layoutWidth,
      projectHeight * (1 - margin) / y,
    ),
  );
  if (!scale.isFinite || scale < .05) {
    throw const FormatException(
        'This layout is too large. Use shorter lines or a smaller base font.');
  }
  final start = Offset((projectWidth - layoutWidth * scale) / 2,
      (projectHeight - y * scale) / 2);
  for (var i = 0; i < result.length; i++) {
    final at = start + offsets[i] * scale;
    result[i]
      ..x = at.dx
      ..y = at.dy
      ..scale = scale;
  }
  return result;
}

class TypeComposerDialog extends StatefulWidget {
  const TypeComposerDialog({
    super.key,
    required this.document,
    required this.source,
    required this.images,
  });

  final Project document;
  final Layer source;
  final Map<String, ui.Image> images;

  @override
  State<TypeComposerDialog> createState() => _TypeComposerDialogState();
}

class _TypeComposerDialogState extends State<TypeComposerDialog> {
  late final input = TextEditingController(
    text: widget.source.text.characters.take(maxTypeInput).join(),
  );
  TypeLayout layout = TypeLayout.spotlight;
  double gap = .16, emphasis = 1.5, inset = .1;
  bool words = false, group = true, hideSource = true;
  int? highlight;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final project = widget.document, source = widget.source;
    final pieces = typePieces(input.text, words: words);
    final spec = (
      pieces: pieces,
      layout: layout,
      gap: gap,
      emphasis: emphasis,
      inset: inset,
      highlight: highlight,
      group: group,
      hideSource: hideSource,
    );
    final room = math.min(maxTypePieces, 200 - project.layers.length);
    final theme = Theme.of(context);
    final preview = Project()
      ..width = project.width
      ..height = project.height
      ..bg = project.bg
      ..transparent = project.transparent;
    String? error;
    if (room < 2) {
      error = 'Free up at least two layer slots.';
    } else if (pieces.length < 2) {
      error =
          words ? 'Enter at least two words.' : 'Put each piece on a new line.';
    } else if (pieces.length > room) {
      error =
          'Use at most $room ${words ? 'words' : 'lines'} for this project.';
    } else {
      try {
        var index = 0;
        preview.layers =
            composeType(project, source, spec, () => 'type-preview-${index++}');
      } on FormatException catch (e) {
        error = e.message;
      }
    }
    Widget slider(String label, double value, double min, double max, int steps,
            ValueChanged<double> onChange, String formatted) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('$label · $formatted', style: theme.textTheme.labelMedium),
            Slider(
              value: value,
              min: min,
              max: max,
              divisions: steps,
              label: formatted,
              semanticFormatterCallback: (_) => '$label $formatted',
              onChanged: onChange,
            ),
          ],
        );
    final palette = <int>{
      0xffb9f56a,
      0xffffc971,
      0xff7adbd1,
      0xffff8caa,
      if (project.extra['palette'] case final List colors)
        ...colors
            .whereType<int>()
            .where((color) => color >= 0 && color <= 0xffffffff)
            .take(6),
    };
    return StudioPreviewDialog(
      title: 'Type Composer',
      preview: ColoredBox(
        color: theme.colorScheme.surfaceContainer,
        child: error != null
            ? Center(
                child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(error, textAlign: TextAlign.center),
              ))
            : LayoutBuilder(builder: (context, constraints) {
                final fit = math.min(constraints.maxWidth / project.width,
                    constraints.maxHeight / project.height);
                return Center(
                    child: SizedBox(
                  width: project.width * fit,
                  height: project.height * fit,
                  child: CustomPaint(
                    painter: ArtPainter(StudioRenderer(preview, widget.images),
                        const {}, false, fit),
                    child: const SizedBox.expand(),
                  ),
                ));
              }),
      ),
      tabs: [
        for (final choice in TypeLayout.values)
          ChoiceChip(
            avatar: Icon(choice.icon, size: 16),
            label: Text(choice.label),
            selected: choice == layout,
            onSelected: (_) => setState(() => layout = choice),
          ),
      ],
      controls: ListView(
        padding: const EdgeInsets.fromLTRB(3, 4, 3, 10),
        children: [
          TextField(
            key: const ValueKey('type-composer-input'),
            controller: input,
            minLines: 2,
            maxLines: 3,
            maxLength: maxTypeInput,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Composition text',
              border: OutlineInputBorder(),
            ),
          ),
          Wrap(spacing: 6, children: [
            for (final byWord in [false, true])
              ChoiceChip(
                label: Text(byWord ? 'By word' : 'By line'),
                selected: words == byWord,
                onSelected: (_) => setState(() => words = byWord),
              ),
          ]),
          const SizedBox(height: 6),
          Text('${pieces.length} editable layers · preview shows new text only',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          slider('Line gap', gap, 0, .7, 35, (v) => setState(() => gap = v),
              '${(gap * 100).round()}%'),
          slider(
              'First line size',
              emphasis,
              1,
              2.5,
              30,
              (v) => setState(() => emphasis = v),
              '${emphasis.toStringAsFixed(2)}×'),
          slider('Canvas inset', inset, .04, .28, 24,
              (v) => setState(() => inset = v), '${(inset * 100).round()}%'),
          Text('First line accent', style: theme.textTheme.labelMedium),
          Wrap(spacing: 4, runSpacing: 4, children: [
            ChoiceChip(
                label: const Text('Original'),
                selected: highlight == null,
                onSelected: (_) => setState(() => highlight = null)),
            for (final color in palette)
              IconButton(
                tooltip:
                    'Accent #${color.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
                isSelected: highlight == color,
                onPressed: () => setState(() => highlight = color),
                icon: Icon(Icons.circle, color: Color(color), size: 20),
                selectedIcon:
                    Icon(Icons.check_circle, color: Color(color), size: 20),
              ),
          ]),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Group new layers'),
              value: group,
              onChanged: (v) => setState(() => group = v)),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hide original layer'),
              value: hideSource,
              onChanged: (v) => setState(() => hideSource = v)),
          const Text(
              'Creates straight text layers from the base style. The original keeps its path, warp and inline formatting.'),
        ],
      ),
      applyLabel: 'Create text layers',
      onDismiss: () => Navigator.pop(context),
      onApply: error == null ? () => Navigator.pop(context, spec) : null,
    );
  }
}
