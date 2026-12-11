import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'model.dart';

/// The editing box of a source layer in artboard coordinates. The box is
/// captured before opening the sheet so placement doesn't depend on the UI zoom.
class StudioSheetItem {
  const StudioSheetItem(this.layer, {this.bounds});
  final Layer layer;
  final Rect? bounds;
  Rect get visualBounds {
    final b = bounds;
    if (b != null && b.isFinite && !b.isEmpty) return b;
    final w = layer.w * layer.scale;
    final h = layer.h * layer.scale;
    return Rect.fromCenter(
      center: Offset(layer.x, layer.y),
      width: w,
      height: h,
    );
  }
}

enum SheetOrder { stack, name, position }

enum SheetLabels { off, below, above }

enum SheetCaption { name, number, both }

enum SheetAlign { left, center, right }

enum SheetReading { rows, columns, zigzag }

class StudioSheetOptions {
  const StudioSheetOptions({
    this.columns = 3,
    this.gapX = 16,
    this.gapY = 16,
    this.left = 28,
    this.top = 28,
    this.right = 28,
    this.bottom = 28,
    this.padding = 10,
    this.fit = .92,
    this.upscale = false,
    this.order = SheetOrder.stack,
    this.reverse = false,
    this.reading = SheetReading.rows,
    this.cards = true,
    this.cardColor = 0xff272d33,
    this.alternate = false,
    this.alternateColor = 0xff353e42,
    this.radius = 14,
    this.border = 0,
    this.borderColor = 0xffb9f56a,
    this.labels = SheetLabels.below,
    this.caption = SheetCaption.name,
    this.labelSize = 24,
    this.labelColor = 0xffeeeeee,
    this.labelAlign = SheetAlign.center,
    this.start = 1,
    this.groupCopies = false,
  });
  final int columns, start;
  final double gapX,
      gapY,
      left,
      top,
      right,
      bottom,
      padding,
      fit,
      radius,
      border,
      labelSize;
  final bool upscale, reverse, cards, alternate, groupCopies;
  final int cardColor, alternateColor, borderColor, labelColor;
  final SheetOrder order;
  final SheetLabels labels;
  final SheetCaption caption;
  final SheetAlign labelAlign;
  final SheetReading reading;
}

class StudioSheetSlot {
  const StudioSheetSlot(this.card, this.art, this.caption);
  final Rect card, art;
  final Rect? caption;
}

double _bound(double x, double min, double max) =>
    !x.isFinite ? min : x.clamp(min, max).toDouble();

List<StudioSheetSlot> studioSheetSlots(
  Size size,
  int count,
  StudioSheetOptions o,
) {
  if (count < 1 ||
      count > 200 ||
      !size.isFinite ||
      size.width < 16 ||
      size.height < 16) {
    throw const FormatException(
      'Choose at least one visible layer and a valid artboard.',
    );
  }
  final columns = math.min(o.columns.clamp(1, 12).toInt(), count);
  final rows = (count / columns).ceil();
  final left = _bound(o.left, 0, size.width),
      right = _bound(o.right, 0, size.width);
  final top = _bound(o.top, 0, size.height),
      bottom = _bound(o.bottom, 0, size.height);
  final gapX = _bound(o.gapX, 0, size.width),
      gapY = _bound(o.gapY, 0, size.height);
  final width = (size.width - left - right - (columns - 1) * gapX) / columns;
  final height = (size.height - top - bottom - (rows - 1) * gapY) / rows;
  final pad = _bound(o.padding, 0, 1000);
  final labelHeight = o.labels == SheetLabels.off
      ? 0.0
      : _bound(o.labelSize, 8, 100) * 1.35 + 4;
  if (width - 2 * pad < 8 || height - 2 * pad - labelHeight < 8) {
    throw const FormatException(
      'Cells are too small. Reduce columns, gaps, margins, padding or labels.',
    );
  }
  return List.generate(count, (i) {
    final row = o.reading == SheetReading.columns ? i % rows : i ~/ columns;
    var col = o.reading == SheetReading.columns ? i ~/ rows : i % columns;
    if (o.reading == SheetReading.zigzag && row.isOdd) col = columns - 1 - col;
    final card = Rect.fromLTWH(
      left + col * (width + gapX),
      top + row * (height + gapY),
      width,
      height,
    );
    final inner = card.deflate(pad);
    final above = o.labels == SheetLabels.above;
    final caption = labelHeight == 0
        ? null
        : Rect.fromLTWH(
            inner.left,
            above ? inner.top : inner.bottom - labelHeight,
            inner.width,
            labelHeight,
          );
    final art = Rect.fromLTWH(
      inner.left,
      inner.top + (above ? labelHeight : 0),
      inner.width,
      inner.height - labelHeight,
    );
    return StudioSheetSlot(card, art, caption);
  });
}

List<Layer> buildStudioContactSheet(
  Size size,
  List<StudioSheetItem> items,
  StudioSheetOptions o, {
  required String Function() uid,
  required int maxLayers,
}) {
  final eligible = items.where((item) => item.layer.visible).toList();
  final slots = studioSheetSlots(size, eligible.length, o);
  final each = 1 + (o.cards ? 1 : 0) + (o.labels == SheetLabels.off ? 0 : 1);
  if (eligible.length * each > maxLayers) {
    throw const FormatException(
      'Not enough layer slots. Turn off cards or labels, or select fewer layers.',
    );
  }
  // Tie-break by original stack to make naming and stacking deterministic.
  final stack = {for (var i = 0; i < eligible.length; i++) eligible[i]: i};
  int byStack(StudioSheetItem a, StudioSheetItem b) =>
      stack[a]!.compareTo(stack[b]!);
  if (o.order == SheetOrder.name) {
    eligible.sort((a, b) {
      final c = a.layer.name.toLowerCase().compareTo(
        b.layer.name.toLowerCase(),
      );
      return c == 0 ? byStack(a, b) : c;
    });
  } else if (o.order == SheetOrder.position) {
    eligible.sort((a, b) {
      var c = a.layer.y.compareTo(b.layer.y);
      if (c == 0) c = a.layer.x.compareTo(b.layer.x);
      return c == 0 ? byStack(a, b) : c;
    });
  }
  final ordered = o.reverse ? eligible.reversed.toList() : eligible;
  final cards = <Layer>[], copies = <Layer>[], labels = <Layer>[];
  final sheetGroup = o.groupCopies ? uid() : '';
  for (var i = 0; i < ordered.length; i++) {
    final source = ordered[i].layer,
        bounds = ordered[i].visualBounds,
        slot = slots[i];
    final ratio =
        math.min(
          slot.art.width / bounds.width,
          slot.art.height / bounds.height,
        ) *
        _bound(o.fit, .1, 1);
    if (!ratio.isFinite || ratio * source.scale < .05) {
      throw const FormatException(
        'An object is too large to fit. Use fewer cells or larger cells.',
      );
    }
    final scale = math.min(
      o.upscale ? ratio : math.min(ratio, 1.0),
      10 / source.scale,
    );
    final offset = (Offset(source.x, source.y) - bounds.center) * scale;
    final center = slot.art.center + offset;
    final copy =
        Layer.fromJson(
            Map<String, dynamic>.from(
              jsonDecode(jsonEncode(source.toJson())) as Map,
            ),
          )
          ..id = uid()
          ..name = '${source.name} · Sheet'
          ..group = sheetGroup
          ..locked = false
          ..x = center.dx
          ..y = center.dy
          ..scale = source.scale * scale;
    // Clipping refers to the original layer immediately below this object.
    // In the new sheet it would clip to an unrelated card or neighboring cell.
    copy.extra.remove('clipBelow');
    copies.add(copy);
    if (o.cards) {
      final rowColor = o.alternate && i.isOdd ? o.alternateColor : o.cardColor;
      cards.add(
        Layer(
            uid(),
            'shape',
            'Sheet card ${i + 1}',
            slot.card.center.dx,
            slot.card.center.dy,
          )
          ..w = slot.card.width
          ..h = slot.card.height
          ..group = sheetGroup
          ..fill = rowColor
          ..radius = _bound(
            o.radius,
            0,
            math.min(slot.card.width, slot.card.height) / 2,
          )
          ..stroke = _bound(o.border, 0, 40)
          ..strokeColor = o.borderColor,
      );
    }
    if (slot.caption case final caption?) {
      final number = (o.start.clamp(0, 9999).toInt() + i).toString();
      final text = switch (o.caption) {
        SheetCaption.number => number,
        SheetCaption.name => source.name,
        SheetCaption.both => '$number · ${source.name}',
      };
      labels.add(
        Layer(
            uid(),
            'text',
            'Sheet label ${i + 1}',
            caption.center.dx,
            caption.center.dy,
          )
          ..text = text.replaceAll('\n', ' ')
          ..w = caption.width
          ..h = caption.height
          ..size = _bound(o.labelSize, 8, 100)
          ..fill = o.labelColor
          ..weight = 4
          ..align = o.labelAlign.index
          ..group = sheetGroup
          ..extra = {'box': 'Fixed box'},
      );
    }
  }
  return [...cards, ...copies, ...labels];
}

class StudioContactSheetDialog extends StatefulWidget {
  const StudioContactSheetDialog({
    super.key,
    required this.size,
    required this.items,
    this.maxLayers = 200,
  });
  final Size size;
  final List<StudioSheetItem> items;
  final int maxLayers;
  @override
  State<StudioContactSheetDialog> createState() =>
      _StudioContactSheetDialogState();
}

class _StudioContactSheetDialogState extends State<StudioContactSheetDialog> {
  final Map<String, double> knobs = {};
  final Map<String, int> colors = {};
  final Map<String, bool> switches = {};
  SheetOrder order = SheetOrder.stack;
  SheetLabels labels = SheetLabels.below;
  SheetCaption caption = SheetCaption.name;
  SheetAlign alignment = SheetAlign.center;
  SheetReading reading = SheetReading.rows;
  int tab = 0;
  double n(String key, double initial) => knobs[key] ?? initial;
  bool f(String key, bool initial) => switches[key] ?? initial;
  int c(String key, int initial) => colors[key] ?? initial;
  int get itemCount => widget.items.where((item) => item.layer.visible).length;
  double get unit => math.min(widget.size.width, widget.size.height);
  StudioSheetOptions get options => StudioSheetOptions(
    columns: n('Columns', 3).round(),
    gapX: n('Horizontal gap', 1.5) * unit / 100,
    gapY: n('Vertical gap', 1.5) * unit / 100,
    left: n('Left margin', 2.5) * unit / 100,
    top: n('Top margin', 2.5) * unit / 100,
    right: n('Right margin', 2.5) * unit / 100,
    bottom: n('Bottom margin', 2.5) * unit / 100,
    padding: n('Cell padding', 1) * unit / 100,
    fit: n('Fit', 92) / 100,
    upscale: f('Enlarge small layers', false),
    order: order,
    reverse: f('Reverse order', false),
    reading: reading,
    cards: f('Editable cards', true),
    cardColor: c('Card fill', 0xff272d33),
    alternate: f('Alternate cards', false),
    alternateColor: c('Alternate fill', 0xff353e42),
    radius: n('Corner radius', 14),
    border: n('Border width', 0),
    borderColor: c('Border color', 0xffb9f56a),
    labels: labels,
    caption: caption,
    labelSize: n('Label size', 24),
    labelColor: c('Label color', 0xffeeeeee),
    labelAlign: alignment,
    start: n('Start number', 1).round(),
    groupCopies: f('Group sheet layers', false),
  );
  Widget slider(
    String name,
    double initial,
    double min,
    double max, {
    bool whole = false,
    String unit = '',
  }) {
    final value = n(name, initial).clamp(min, max).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('$name · ${value.toStringAsFixed(whole ? 0 : 1)}$unit'),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: whole ? (max - min).round() : null,
          onChanged: (v) => setState(() => knobs[name] = v),
          semanticFormatterCallback: (v) =>
              '${v.toStringAsFixed(whole ? 0 : 1)}$unit',
        ),
      ],
    );
  }

  Widget toggle(String name, bool initial) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(name),
    value: f(name, initial),
    onChanged: (v) => setState(() => switches[name] = v),
  );
  Widget choices<T extends Enum>(
    String name,
    List<T> values,
    T selected,
    ValueChanged<T> change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(name),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.hardEdge,
        child: Row(
          children: [
            for (final value in values)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(
                    value.name[0].toUpperCase() + value.name.substring(1),
                  ),
                  selected: selected == value,
                  onSelected: (_) => setState(() => change(value)),
                ),
              ),
          ],
        ),
      ),
    ],
  );
  Widget swatches(String label, int initial) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.hardEdge,
        child: Row(
          children: [
            for (final (color, name) in [
              (initial, 'Default'),
              (0xff15191e, 'Ink'),
              (0xfffaf4e4, 'Cream'),
              (0xffb9f56a, 'Lime'),
              (0xffee8cb6, 'Rose'),
              (0xff4bb5ed, 'Sky'),
              (0xfff1b35a, 'Amber'),
            ])
              Tooltip(
                message: '$label: $name',
                child: IconButton(
                  onPressed: () => setState(() => colors[label] = color),
                  icon: Icon(
                    c(label, initial) == color
                        ? Icons.check_circle
                        : Icons.circle,
                    color: Color(color),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final o = options;
    final total =
        itemCount *
        (1 + (o.cards ? 1 : 0) + (o.labels == SheetLabels.off ? 0 : 1));
    List<StudioSheetSlot> slots = [];
    String? error;
    try {
      slots = studioSheetSlots(widget.size, itemCount, o);
    } on FormatException catch (e) {
      error = e.message;
    }
    if (total > widget.maxLayers)
      error =
          'Too many layers. Disable cards or labels, or choose fewer objects.';
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      scrollable: true,
      title: const Text('Contact sheet'),
      content: SizedBox(
        width: 430,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 85,
              child: CustomPaint(
                painter: _SheetMap(
                  widget.size,
                  slots,
                  o,
                  Theme.of(context).colorScheme,
                ),
              ),
            ),
            Text('$itemCount objects · $total new editable layers'),
            if (error != null)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.hardEdge,
              child: Row(
                children: [
                  for (final entry in [
                    (0, 'Layout', Icons.grid_view),
                    (1, 'Cards', Icons.crop_square),
                    (2, 'Labels', Icons.title),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        avatar: Icon(entry.$3, size: 16),
                        label: Text(entry.$2),
                        selected: tab == entry.$1,
                        onSelected: (_) => setState(() => tab = entry.$1),
                      ),
                    ),
                ],
              ),
            ),
            if (tab == 0) ...[
              slider('Columns', 3, 1, 12, whole: true),
              choices(
                'Read order',
                SheetReading.values,
                reading,
                (v) => reading = v,
              ),
              choices(
                'Sort objects',
                SheetOrder.values,
                order,
                (v) => order = v,
              ),
              toggle('Reverse order', false),
              slider('Horizontal gap', 1.5, 0, 12, unit: '%'),
              slider('Vertical gap', 1.5, 0, 12, unit: '%'),
              slider('Left margin', 2.5, 0, 25, unit: '%'),
              slider('Top margin', 2.5, 0, 25, unit: '%'),
              slider('Right margin', 2.5, 0, 25, unit: '%'),
              slider('Bottom margin', 2.5, 0, 25, unit: '%'),
              slider('Cell padding', 1, 0, 10, unit: '%'),
              slider('Fit', 92, 25, 100, whole: true, unit: '%'),
              toggle('Enlarge small layers', false),
              toggle('Group sheet layers', false),
            ] else if (tab == 1) ...[
              toggle('Editable cards', true),
              if (o.cards) ...[
                swatches('Card fill', 0xff272d33),
                toggle('Alternate cards', false),
                if (o.alternate) swatches('Alternate fill', 0xff353e42),
                slider('Corner radius', 14, 0, 180, whole: true, unit: ' px'),
                slider('Border width', 0, 0, 40, whole: true, unit: ' px'),
                if (o.border > 0) swatches('Border color', 0xffb9f56a),
              ],
            ] else ...[
              choices(
                'Label placement',
                SheetLabels.values,
                labels,
                (v) => labels = v,
              ),
              if (labels != SheetLabels.off) ...[
                choices(
                  'Label text',
                  SheetCaption.values,
                  caption,
                  (v) => caption = v,
                ),
                if (caption != SheetCaption.name)
                  slider('Start number', 1, 0, 100, whole: true),
                slider('Label size', 24, 8, 100, whole: true, unit: ' px'),
                swatches('Label color', 0xffeeeeee),
                choices(
                  'Label alignment',
                  SheetAlign.values,
                  alignment,
                  (v) => alignment = v,
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Cancel',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        ),
        FilledButton(
          onPressed: error != null ? null : () => Navigator.pop(context, o),
          child: const Text('Create sheet'),
        ),
      ],
    );
  }
}

class _SheetMap extends CustomPainter {
  _SheetMap(this.artboard, this.slots, this.options, this.colors);
  final Size artboard;
  final List<StudioSheetSlot> slots;
  final StudioSheetOptions options;
  final ColorScheme colors;
  @override
  void paint(Canvas canvas, Size size) {
    if (artboard.isEmpty) return;
    final s =
        math.min(size.width / artboard.width, size.height / artboard.height) *
        .92;
    final offset =
        size.center(Offset.zero) -
        Offset(artboard.width * s / 2, artboard.height * s / 2);
    Rect map(Rect r) => Rect.fromLTWH(
      offset.dx + r.left * s,
      offset.dy + r.top * s,
      r.width * s,
      r.height * s,
    );
    canvas.drawRect(
      map(Offset.zero & artboard),
      Paint()..color = colors.surfaceContainerHighest,
    );
    for (var i = 0; i < slots.length; i++) {
      final slot = slots[i];
      if (options.cards)
        canvas.drawRect(
          map(slot.card),
          Paint()
            ..color = Color(
              options.alternate && i.isOdd
                  ? options.alternateColor
                  : options.cardColor,
            ),
        );
      canvas.drawRect(
        map(slot.art.deflate(math.min(slot.art.width, slot.art.height) * .16)),
        Paint()..color = colors.primary.withOpacity(.55),
      );
      if (slot.caption case final caption?)
        canvas.drawRect(
          map(caption),
          Paint()..color = Color(options.labelColor).withOpacity(.4),
        );
    }
  }

  @override
  bool shouldRepaint(_SheetMap oldDelegate) => true;
}
