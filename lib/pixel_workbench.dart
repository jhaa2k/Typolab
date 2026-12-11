import 'dart:convert';
import 'dart:math' as math;

import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'model.dart';

enum MotifLayout { brick, diagonal, wave, spiral, goldenAngle }

enum MotifFacing { original, outward, tangent, alternate }

enum MotifPalette { original, alternating, spectrum, tonal }

enum MotifAnchor { layer, canvas }

class MotifSpec {
  const MotifSpec({
    this.layout = MotifLayout.wave,
    this.count = 12,
    this.columns = 4,
    this.spanX = 600,
    this.spanY = 600,
    this.phase = 0,
    this.turns = 2,
    this.waveCycles = 2,
    this.facing = MotifFacing.original,
    this.rotationStep = 0,
    this.scaleStart = 1,
    this.scaleEnd = 1,
    this.opacityStart = 1,
    this.opacityEnd = 1,
    this.palette = MotifPalette.original,
    this.anchor = MotifAnchor.layer,
    this.group = true,
    this.behind = false,
  });
  final MotifLayout layout;
  final int count, columns;
  final double spanX,
      spanY,
      phase,
      turns,
      waveCycles,
      rotationStep,
      scaleStart,
      scaleEnd,
      opacityStart,
      opacityEnd;
  final MotifFacing facing;
  final MotifPalette palette;
  final MotifAnchor anchor;
  final bool group, behind;
}

List<Offset> motifOffsets(MotifSpec settings) {
  final n = settings.count.clamp(1, 48).toInt();
  final cols = settings.columns.clamp(2, 10).toInt();
  final angle = settings.phase * math.pi / 180;
  Offset rotate(Offset value) => Offset(
        value.dx * math.cos(angle) - value.dy * math.sin(angle),
        value.dx * math.sin(angle) + value.dy * math.cos(angle),
      );
  return List.generate(n, (i) {
    final progress = n == 1 ? .5 : i / (n - 1);
    final rows = (n / cols).ceil();
    final x = cols == 1 ? 0.0 : (i % cols) / (cols - 1) - .5;
    final y = rows == 1 ? 0.0 : (i ~/ cols) / (rows - 1) - .5;
    final raw = switch (settings.layout) {
      MotifLayout.brick => Offset(
          (x + (i ~/ cols).isOdd.toInt() * .5 / cols) * settings.spanX,
          y * settings.spanY,
        ),
      MotifLayout.diagonal => Offset(
          (progress - .5) * settings.spanX,
          (.5 - progress) * settings.spanY,
        ),
      MotifLayout.wave => Offset(
          (progress - .5) * settings.spanX,
          math.sin(progress * math.pi * 2 * settings.waveCycles) *
              settings.spanY /
              2,
        ),
      MotifLayout.spiral => Offset(
          math.cos(progress * math.pi * 2 * settings.turns) *
              progress *
              settings.spanX /
              2,
          math.sin(progress * math.pi * 2 * settings.turns) *
              progress *
              settings.spanY /
              2,
        ),
      MotifLayout.goldenAngle => Offset(
          math.cos(i * 2.39996323) *
              math.sqrt(n == 1 ? 0 : i / (n - 1)) *
              settings.spanX /
              2,
          math.sin(i * 2.39996323) *
              math.sqrt(n == 1 ? 0 : i / (n - 1)) *
              settings.spanY /
              2,
        ),
    };
    return rotate(raw);
  });
}

extension on bool {
  int toInt() => this ? 1 : 0;
}

List<Layer> makeMotifCopies(
  Layer source,
  MotifSpec spec,
  Offset anchor,
  String Function() uid,
) {
  final offsets = motifOffsets(spec);
  final group = spec.group ? uid() : '';
  final original = jsonEncode(source.toJson());
  double tween(double from, double to, double progress) =>
      from + (to - from) * progress;
  return List.generate(offsets.length, (i) {
    final t = offsets.length == 1 ? 0.0 : i / (offsets.length - 1);
    final offset = offsets[i];
    final outward =
        offset.distanceSquared < .001 ? 0.0 : offset.direction * 180 / math.pi;
    final facing = switch (spec.facing) {
      MotifFacing.original => 0.0,
      MotifFacing.outward => outward,
      MotifFacing.tangent => outward + 90,
      MotifFacing.alternate => i.isOdd ? 180.0 : 0.0,
    };
    final copy =
        Layer.fromJson(Map<String, dynamic>.from(jsonDecode(original) as Map))
          ..id = uid()
          ..name = '${source.name} · ${i + 1}'
          ..group = group
          ..locked = false
          ..x = anchor.dx + offset.dx
          ..y = anchor.dy + offset.dy
          ..rotation = (source.rotation + spec.rotationStep * i + facing) % 360
          ..scale = (source.scale * tween(spec.scaleStart, spec.scaleEnd, t))
              .clamp(.05, 5)
              .toDouble()
          ..opacity =
              (source.opacity * tween(spec.opacityStart, spec.opacityEnd, t))
                  .clamp(0, 1)
                  .toDouble();
    final base = HSLColor.fromColor(Color(source.fill));
    switch (spec.palette) {
      case MotifPalette.original:
        break;
      case MotifPalette.alternating:
        copy.fill = i.isOdd ? source.fill2 : source.fill;
        break;
      case MotifPalette.spectrum:
        copy.fill = base
            .withHue((base.hue + t * 300) % 360)
            .withSaturation(math.max(.4, base.saturation))
            .toColor()
            .value;
        break;
      case MotifPalette.tonal:
        copy.fill = base
            .withLightness(
              (base.lightness - .18 + t * .36).clamp(.08, .92).toDouble(),
            )
            .toColor()
            .value;
        break;
    }
    return copy;
  });
}

class MotifDialog extends StatefulWidget {
  const MotifDialog({
    super.key,
    required this.available,
    required this.canvasSize,
    required this.allowPalette,
  });
  final int available;
  final Size canvasSize;
  final bool allowPalette;
  @override
  State<MotifDialog> createState() => _MotifDialogState();
}

class _MotifDialogState extends State<MotifDialog> {
  MotifLayout layout = MotifLayout.wave;
  MotifFacing facing = MotifFacing.original;
  MotifPalette palette = MotifPalette.original;
  MotifAnchor anchor = MotifAnchor.layer;
  late double count = math.min(12, limit).toDouble();
  int get limit => widget.available.clamp(1, 48).toInt();
  double columns = 4,
      width = .65,
      height = .55,
      phase = 0,
      turns = 2,
      cycles = 2,
      rotation = 0,
      scaleStart = 1,
      scaleEnd = 1,
      opacityStart = 1,
      opacityEnd = 1;
  bool group = true, behind = false;
  MotifSpec get spec => MotifSpec(
        layout: layout,
        count: count.round(),
        columns: columns.round(),
        spanX: width * widget.canvasSize.width,
        spanY: height * widget.canvasSize.height,
        phase: phase,
        turns: turns,
        waveCycles: cycles,
        facing: facing,
        rotationStep: rotation,
        scaleStart: scaleStart,
        scaleEnd: scaleEnd,
        opacityStart: opacityStart,
        opacityEnd: opacityEnd,
        palette: palette,
        anchor: anchor,
        group: group,
        behind: behind,
      );
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Motif studio'),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 100,
                child: CustomPaint(
                  painter: _MotifMap(
                    spec,
                    Theme.of(context).colorScheme.primary,
                    widget.canvasSize,
                  ),
                ),
              ),
              const Text(
                'Placement preview. Copies stay editable and the source is untouched.',
              ),
              StudioOptions<MotifLayout>(
                label: 'Arrangement',
                options: MotifLayout.values,
                value: layout,
                display: (e) => switch (e) {
                  MotifLayout.goldenAngle => 'Golden angle',
                  _ => humanize(e.name),
                },
                changed: (v) => setState(() => layout = v),
              ),
              StudioOptions<MotifAnchor>(
                label: 'Anchor',
                options: MotifAnchor.values,
                value: anchor,
                display: (e) => humanize(e.name),
                changed: (v) => setState(() => anchor = v),
              ),
              workSlider(
                'Copies',
                count,
                1,
                limit.toDouble(),
                (v) => setState(() => count = v),
                whole: true,
              ),
              if (layout == MotifLayout.brick)
                workSlider(
                  'Brick columns',
                  columns,
                  2,
                  10,
                  (v) => setState(() => columns = v),
                  whole: true,
                ),
              workSlider(
                'Horizontal span',
                width,
                .1,
                1.5,
                (v) => setState(() => width = v),
                percent: true,
              ),
              workSlider(
                'Vertical span',
                height,
                .1,
                1.5,
                (v) => setState(() => height = v),
                percent: true,
              ),
              workSlider(
                'Arrangement rotation',
                phase,
                -180,
                180,
                (v) => setState(() => phase = v),
                whole: true,
              ),
              if (layout == MotifLayout.spiral)
                workSlider(
                  'Spiral turns',
                  turns,
                  .5,
                  8,
                  (v) => setState(() => turns = v),
                ),
              if (layout == MotifLayout.wave)
                workSlider(
                  'Wave cycles',
                  cycles,
                  .5,
                  8,
                  (v) => setState(() => cycles = v),
                ),
              StudioOptions<MotifFacing>(
                label: 'Object facing',
                options: MotifFacing.values,
                value: facing,
                display: (e) => humanize(e.name),
                changed: (v) => setState(() => facing = v),
              ),
              workSlider(
                'Rotation per copy',
                rotation,
                -45,
                45,
                (v) => setState(() => rotation = v),
                whole: true,
              ),
              workSlider(
                'First size',
                scaleStart,
                .1,
                2,
                (v) => setState(() => scaleStart = v),
                percent: true,
              ),
              workSlider(
                'Last size',
                scaleEnd,
                .1,
                2,
                (v) => setState(() => scaleEnd = v),
                percent: true,
              ),
              workSlider(
                'First opacity',
                opacityStart,
                0,
                1,
                (v) => setState(() => opacityStart = v),
                percent: true,
              ),
              workSlider(
                'Last opacity',
                opacityEnd,
                0,
                1,
                (v) => setState(() => opacityEnd = v),
                percent: true,
              ),
              if (widget.allowPalette)
                StudioOptions<MotifPalette>(
                  label: 'Color sequence',
                  options: MotifPalette.values,
                  value: palette,
                  display: (e) => humanize(e.name),
                  changed: (v) => setState(() => palette = v),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Group the copies'),
                value: group,
                onChanged: (v) => setState(() => group = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Place behind source'),
                value: behind,
                onChanged: (v) => setState(() => behind = v),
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
            onPressed: () => Navigator.pop(context, spec),
            child: Text('Make ${count.round()} copies'),
          ),
        ],
      );
}

class _MotifMap extends CustomPainter {
  _MotifMap(this.spec, this.color, this.canvasSize);
  final MotifSpec spec;
  final Color color;
  final Size canvasSize;
  @override
  void paint(Canvas canvas, Size size) {
    final factor = math.min(
          size.width / canvasSize.width,
          size.height / canvasSize.height,
        ) *
        .82;
    final center = size.center(Offset.zero);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      Paint()..color = Colors.black26,
    );
    for (final point in motifOffsets(spec)) {
      canvas.drawCircle(center + point * factor, 3.4, Paint()..color = color);
    }
    canvas.drawCircle(
      center,
      5,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _MotifMap old) => true;
}

String humanize(String name) =>
    name.isEmpty ? name : name[0].toUpperCase() + name.substring(1);
Widget workSlider(
  String title,
  double value,
  double min,
  double max,
  ValueChanged<double> changed, {
  bool whole = false,
  bool percent = false,
}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$title · ${percent ? '${(100 * value).round()}%' : whole ? value.round() : value.toStringAsFixed(2)}',
        ),
        Slider(
          semanticFormatterCallback: (v) => percent
              ? '${(v * 100).round()} percent'
              : v.toStringAsFixed(whole ? 0 : 2),
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: whole && max > min ? (max - min).round() : null,
          onChanged: max > min ? changed : null,
        ),
      ],
    );

class StudioOptions<T> extends StatelessWidget {
  const StudioOptions({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.display,
    required this.changed,
  });
  final String label;
  final List<T> options;
  final T value;
  final String Function(T) display;
  final ValueChanged<T>? changed;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.hardEdge,
            child: Row(
              children: [
                for (final v in options)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(display(v)),
                      selected: v == value,
                      onSelected: changed == null ? null : (_) => changed!(v),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
}

class TextBatchSpec {
  const TextBatchSpec({
    this.find = '',
    this.replacement = '',
    this.prefix = '',
    this.suffix = '',
    this.caseSensitive = false,
    this.wholeWord = false,
    this.firstOnly = false,
    this.stripEdges = false,
    this.squeezeSpaces = false,
    this.dropBlank = false,
    this.reverseLines = false,
    this.number = false,
    this.start = 1,
    this.step = 1,
    this.digits = 2,
    this.caseMode = 'Keep',
    this.selectedOnly = true,
  });
  final String find, replacement, prefix, suffix, caseMode;
  final bool caseSensitive,
      wholeWord,
      firstOnly,
      stripEdges,
      squeezeSpaces,
      dropBlank,
      reverseLines,
      number,
      selectedOnly;
  final int start, step, digits;
}

String batchText(String input, TextBatchSpec spec, int index) {
  var text = input;
  if (spec.find.isNotEmpty) {
    final literal = RegExp.escape(spec.find);
    final pattern = RegExp(
      spec.wholeWord
          ? '(?<![\\p{L}\\p{M}\\p{N}_])$literal(?![\\p{L}\\p{M}\\p{N}_])'
          : literal,
      caseSensitive: spec.caseSensitive,
      unicode: true,
    );
    text = spec.firstOnly
        ? text.replaceFirstMapped(pattern, (_) => spec.replacement)
        : text.replaceAllMapped(pattern, (_) => spec.replacement);
  }
  if (spec.stripEdges ||
      spec.dropBlank ||
      spec.reverseLines ||
      spec.squeezeSpaces) {
    var lines = text.split(RegExp(r'\r\n|\r|\n'));
    if (spec.stripEdges) lines = lines.map((s) => s.trim()).toList();
    if (spec.squeezeSpaces)
      lines = lines.map((s) => s.replaceAll(RegExp(r'[ \t]+'), ' ')).toList();
    if (spec.dropBlank)
      lines = lines.where((line) => line.trim().isNotEmpty).toList();
    if (spec.reverseLines) lines = lines.reversed.toList();
    text = lines.join('\n');
  }
  text = switch (spec.caseMode) {
    'Upper' => text.toUpperCase(),
    'Lower' => text.toLowerCase(),
    'Toggle' => text.characters
        .map((c) => c == c.toUpperCase() ? c.toLowerCase() : c.toUpperCase())
        .join(),
    _ => text,
  };
  final number = spec.number
      ? '${(spec.start + index * spec.step).toString().padLeft(spec.digits.clamp(1, 6).toInt(), '0')}. '
      : '';
  final result = '${spec.prefix}$number$text${spec.suffix}';
  final bounded = StringBuffer();
  for (final grapheme in result.characters) {
    if (bounded.length + grapheme.length > 1000) break;
    bounded.write(grapheme);
  }
  return bounded.toString();
}

class BatchTextDialog extends StatefulWidget {
  const BatchTextDialog({
    super.key,
    required this.canUseSelection,
    required this.sample,
  });
  final bool canUseSelection;
  final String sample;
  @override
  State<BatchTextDialog> createState() => _BatchTextDialogState();
}

class _BatchTextDialogState extends State<BatchTextDialog> {
  final fields = List.generate(4, (_) => TextEditingController());
  late bool selected = widget.canUseSelection;
  bool sensitive = false,
      word = false,
      first = false,
      trim = false,
      squeeze = false,
      blank = false,
      reverse = false,
      number = false;
  double start = 1, step = 1, digits = 2;
  String casing = 'Keep';
  TextBatchSpec get spec => TextBatchSpec(
        find: fields[0].text,
        replacement: fields[1].text,
        prefix: fields[2].text,
        suffix: fields[3].text,
        caseSensitive: sensitive,
        wholeWord: word,
        firstOnly: first,
        stripEdges: trim,
        squeezeSpaces: squeeze,
        dropBlank: blank,
        reverseLines: reverse,
        number: number,
        start: start.round(),
        step: step.round(),
        digits: digits.round(),
        caseMode: casing,
        selectedOnly: selected,
      );
  @override
  void dispose() {
    for (final field in fields) {
      field.dispose();
    }
    super.dispose();
  }

  Widget flag(String title, bool value, ValueChanged<bool>? f) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        value: value,
        onChanged: f,
      );
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Batch text'),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                batchText(widget.sample, spec, 0),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              flag(
                'Selected text layers only',
                selected,
                widget.canUseSelection
                    ? (v) => setState(() => selected = v)
                    : null,
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: fields[i],
                    inputFormatters: [LengthLimitingTextInputFormatter(200)],
                    decoration: InputDecoration(
                      labelText: [
                        'Find',
                        'Replace with',
                        'Prefix',
                        'Suffix'
                      ][i],
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              if (fields[0].text.isNotEmpty) ...[
                flag('Match case', sensitive,
                    (v) => setState(() => sensitive = v)),
                flag('Whole words only', word, (v) => setState(() => word = v)),
                flag(
                  'First match per layer',
                  first,
                  (v) => setState(() => first = v),
                ),
              ],
              flag('Trim line edges', trim, (v) => setState(() => trim = v)),
              flag(
                'Collapse repeated spaces',
                squeeze,
                (v) => setState(() => squeeze = v),
              ),
              flag('Remove blank lines', blank,
                  (v) => setState(() => blank = v)),
              flag(
                'Reverse line order',
                reverse,
                (v) => setState(() => reverse = v),
              ),
              StudioOptions<String>(
                label: 'Batch case',
                options: const ['Keep', 'Upper', 'Lower', 'Toggle'],
                value: casing,
                display: (v) => v,
                changed: (v) => setState(() => casing = v),
              ),
              flag(
                'Number layers in stack order',
                number,
                (v) => setState(() => number = v),
              ),
              if (number) ...[
                workSlider(
                  'Start number',
                  start,
                  0,
                  100,
                  (v) => setState(() => start = v),
                  whole: true,
                ),
                workSlider(
                  'Number step',
                  step,
                  1,
                  10,
                  (v) => setState(() => step = v),
                  whole: true,
                ),
                workSlider(
                  'Minimum digits',
                  digits,
                  1,
                  6,
                  (v) => setState(() => digits = v),
                  whole: true,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, spec),
            child: const Text('Apply to text layers'),
          ),
        ],
      );
}
