import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'studio_preview_dialog.dart';

enum QuickLayoutAxis { horizontal, vertical }

enum QuickLayoutAnchor { start, center, end, canvasCenter }

enum QuickCrossAlignment { unchanged, start, center, end }

class QuickLayoutItem {
  const QuickLayoutItem({required this.id, required this.bounds});

  final String id;
  final Rect bounds;
}

class QuickLayoutPlan {
  const QuickLayoutPlan(
    this.moves, {
    this.gap = 0,
    this.outside = 0,
    this.error,
  });
  final Map<String, Offset> moves;
  final double gap;
  final int outside;
  final String? error;
}

/// Distributes transformed *visual edges*, not object centers. Order is stable
/// on ties. A negative gap is explicit and cannot reverse the visual order.
QuickLayoutPlan planQuickLayout(
  List<QuickLayoutItem> items, {
  required Size canvasSize,
  QuickLayoutAxis axis = QuickLayoutAxis.horizontal,
  QuickLayoutAnchor anchor = QuickLayoutAnchor.center,
  QuickCrossAlignment alignment = QuickCrossAlignment.unchanged,
  double? exactGap,
  bool allowOverlap = false,
  bool reverse = false,
}) {
  if (!canvasSize.isFinite || canvasSize.isEmpty) {
    return const QuickLayoutPlan({}, error: 'Invalid canvas size.');
  }
  if (items.length < 2 ||
      items.map((item) => item.id).toSet().length != items.length) {
    return const QuickLayoutPlan(
      {},
      error: 'Select at least two distinct layers.',
    );
  }
  if (items.any((item) => !item.bounds.isFinite || item.bounds.isEmpty)) {
    return const QuickLayoutPlan({}, error: 'A layer has invalid bounds.');
  }
  final horizontal = axis == QuickLayoutAxis.horizontal;
  double near(Rect r) => horizontal ? r.left : r.top;
  double far(Rect r) => horizontal ? r.right : r.bottom;
  double crossNear(Rect r) => horizontal ? r.top : r.left;
  double crossFar(Rect r) => horizontal ? r.bottom : r.right;
  double crossPoint(Rect r) => switch (alignment) {
    QuickCrossAlignment.start => crossNear(r),
    QuickCrossAlignment.center => (crossNear(r) + crossFar(r)) / 2,
    QuickCrossAlignment.end => crossFar(r),
    QuickCrossAlignment.unchanged => 0,
  };

  if (exactGap != null && (!exactGap.isFinite || exactGap.abs() > 8192)) {
    return const QuickLayoutPlan(
      {},
      error: 'Enter a finite gap from −8192 to 8192 px.',
    );
  }
  final overall = items
      .map((item) => item.bounds)
      .reduce((a, b) => a.expandToInclude(b));
  final ordered = items.indexed.toList()
    ..sort((a, b) {
      final cmp = near(a.$2.bounds).compareTo(near(b.$2.bounds));
      return cmp == 0 ? a.$1.compareTo(b.$1) : cmp;
    });
  final sequence = reverse ? ordered.reversed : ordered;
  final sizes = items
      .map((item) => far(item.bounds) - near(item.bounds))
      .toList();
  final sum = sizes.fold(0.0, (a, b) => a + b);
  final minimumGap = allowOverlap ? -sizes.reduce(math.min) + .001 : 0.0;
  if (exactGap != null && exactGap < minimumGap) {
    return QuickLayoutPlan(
      {},
      error: allowOverlap
          ? 'Keep gap above ${minimumGap.toStringAsFixed(2)} px to preserve order.'
          : 'Turn on overlap to use a negative gap.',
    );
  }
  final initialGap = (far(overall) - near(overall) - sum) / (items.length - 1);
  final gap = exactGap ?? math.max(initialGap, minimumGap);
  final length = sum + (items.length - 1) * gap;
  final oldMiddle = (near(overall) + far(overall)) / 2;
  final artMiddle = (horizontal ? canvasSize.width : canvasSize.height) / 2;
  var cursor = switch (anchor) {
    QuickLayoutAnchor.start => near(overall),
    QuickLayoutAnchor.center => oldMiddle - length / 2,
    QuickLayoutAnchor.end => far(overall) - length,
    QuickLayoutAnchor.canvasCenter => artMiddle - length / 2,
  };
  final moves = <String, Offset>{};
  var outside = 0;
  for (final (_, item) in sequence) {
    final a = cursor - near(item.bounds);
    final b = alignment == QuickCrossAlignment.unchanged
        ? 0.0
        : crossPoint(overall) - crossPoint(item.bounds);
    final move = horizontal ? Offset(a, b) : Offset(b, a);
    final placed = item.bounds.shift(move);
    const epsilon = .001;
    if (placed.left < -epsilon ||
        placed.top < -epsilon ||
        placed.right > canvasSize.width + epsilon ||
        placed.bottom > canvasSize.height + epsilon)
      outside++;
    moves[item.id] = move;
    cursor += far(item.bounds) - near(item.bounds) + gap;
  }
  return QuickLayoutPlan(Map.unmodifiable(moves), gap: gap, outside: outside);
}

class QuickLayoutDialog extends StatefulWidget {
  const QuickLayoutDialog({
    super.key,
    required this.items,
    required this.canvasSize,
  });
  final List<QuickLayoutItem> items;
  final Size canvasSize;

  @override
  State<QuickLayoutDialog> createState() => _QuickLayoutDialogState();
}

class _QuickLayoutDialogState extends State<QuickLayoutDialog> {
  final _gap = TextEditingController(text: '24');
  QuickLayoutAxis _axis = QuickLayoutAxis.horizontal;
  QuickLayoutAnchor _anchor = QuickLayoutAnchor.center;
  QuickCrossAlignment _alignment = QuickCrossAlignment.unchanged;
  bool _exact = false;
  bool _overlap = false;
  bool _reverse = false;
  bool _compare = false;

  @override
  void dispose() {
    _gap.dispose();
    super.dispose();
  }

  QuickLayoutPlan get _plan => planQuickLayout(
    widget.items,
    canvasSize: widget.canvasSize,
    axis: _axis,
    anchor: _anchor,
    alignment: _alignment,
    exactGap: _exact
        ? double.tryParse(_gap.text.replaceFirst(',', '.')) ?? double.nan
        : null,
    allowOverlap: _overlap,
    reverse: _reverse,
  );

  Widget _chips<T>(
    String label,
    T selected,
    List<(T, String)> choices,
    ValueChanged<T> pick,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 4),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.hardEdge,
        child: Row(
          children: [
            for (final (value, text) in choices)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(text),
                  selected: selected == value,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => pick(value)),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  void _reset() => setState(() {
    _axis = QuickLayoutAxis.horizontal;
    _anchor = QuickLayoutAnchor.center;
    _alignment = QuickCrossAlignment.unchanged;
    _exact = false;
    _overlap = false;
    _reverse = false;
    _compare = false;
    _gap.text = '24';
  });

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final colors = Theme.of(context).colorScheme;
    return StudioPreviewDialog(
      title: 'Quick layout',
      tabs: const [],
      onDismiss: () => Navigator.pop(context),
      onApply: plan.error == null
          ? () => Navigator.pop(context, plan.moves)
          : null,
      applyLabel: 'Apply layout',
      onReset: _reset,
      onCompare: () => setState(() => _compare = !_compare),
      comparing: _compare,
      preview: Semantics(
        label: _compare
            ? 'Original layer positions'
            : 'Preview of arranged layer positions',
        child: CustomPaint(
          painter: _LayoutPreview(
            widget.canvasSize,
            widget.items,
            _compare ? const {} : plan.moves,
            colors,
          ),
        ),
      ),
      controls: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        children: [
          Text(
            plan.error ??
                (plan.outside == 0
                    ? 'Visual gap: ${plan.gap.toStringAsFixed(1)} px'
                    : '${plan.outside} layer${plan.outside == 1 ? '' : 's'} outside the canvas · gap ${plan.gap.toStringAsFixed(1)} px'),
            style: TextStyle(
              color: plan.error != null || plan.outside > 0
                  ? colors.error
                  : colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          _chips('Direction', _axis, const [
            (QuickLayoutAxis.horizontal, 'Across'),
            (QuickLayoutAxis.vertical, 'Down'),
          ], (value) => _axis = value),
          const SizedBox(height: 8),
          _chips('Spacing', _exact, const [
            (false, 'Equal'),
            (true, 'Exact px'),
          ], (value) => _exact = value),
          if (_exact) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _gap,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              inputFormatters: [LengthLimitingTextInputFormatter(12)],
              decoration: const InputDecoration(
                labelText: 'Exact gap (px)',
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 8),
          _chips('Keep anchor', _anchor, const [
            (QuickLayoutAnchor.start, 'Start'),
            (QuickLayoutAnchor.center, 'Center'),
            (QuickLayoutAnchor.end, 'End'),
            (QuickLayoutAnchor.canvasCenter, 'Canvas center'),
          ], (value) => _anchor = value),
          const SizedBox(height: 8),
          _chips('Cross-axis alignment', _alignment, const [
            (QuickCrossAlignment.unchanged, 'Keep'),
            (QuickCrossAlignment.start, 'Start'),
            (QuickCrossAlignment.center, 'Center'),
            (QuickCrossAlignment.end, 'End'),
          ], (value) => _alignment = value),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow overlap'),
            value: _overlap,
            onChanged: (value) => setState(() => _overlap = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reverse visual order'),
            value: _reverse,
            onChanged: (value) => setState(() => _reverse = value),
          ),
        ],
      ),
    );
  }
}

class _LayoutPreview extends CustomPainter {
  _LayoutPreview(this.artboard, this.items, this.moves, this.colors);

  final Size artboard;
  final List<QuickLayoutItem> items;
  final Map<String, Offset> moves;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (!size.isFinite ||
        size.isEmpty ||
        !artboard.isFinite ||
        artboard.isEmpty)
      return;
    final usableW = math.max(1.0, size.width - 14);
    final usableH = math.max(1.0, size.height - 14);
    final zoom = math.min(usableW / artboard.width, usableH / artboard.height);
    final frameSize = Size(artboard.width * zoom, artboard.height * zoom);
    final origin = Offset(
      (size.width - frameSize.width) / 2,
      (size.height - frameSize.height) / 2,
    );
    final frame = origin & frameSize;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.surfaceContainerHighest,
    );
    canvas.drawRect(frame, Paint()..color = colors.surface);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (final item in items) {
      final b = item.bounds.shift(moves[item.id] ?? Offset.zero);
      if (!b.isFinite || b.isEmpty) continue;
      final mapped = Rect.fromLTRB(
        origin.dx + b.left * zoom,
        origin.dy + b.top * zoom,
        origin.dx + b.right * zoom,
        origin.dy + b.bottom * zoom,
      );
      canvas.drawRect(mapped, Paint()..color = colors.primary.withOpacity(.25));
      canvas.drawRect(
        mapped,
        Paint()
          ..color = colors.primary
          ..style = PaintingStyle.stroke,
      );
    }
    canvas.drawRect(
      frame,
      Paint()
        ..color = colors.outline
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LayoutPreview oldDelegate) =>
      oldDelegate.artboard != artboard ||
      oldDelegate.items != items ||
      oldDelegate.moves != moves ||
      oldDelegate.colors != colors;
}
