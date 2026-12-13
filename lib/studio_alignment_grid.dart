import 'dart:math' as math;

import 'package:flutter/material.dart';

enum AlignAnchor {
  topLeft(0, 0, 'Top left'),
  top(1, 0, 'Top center'),
  topRight(2, 0, 'Top right'),
  left(0, 1, 'Middle left'),
  center(1, 1, 'Center on both axes'),
  right(2, 1, 'Middle right'),
  bottomLeft(0, 2, 'Bottom left'),
  bottom(1, 2, 'Bottom center'),
  bottomRight(2, 2, 'Bottom right');

  const AlignAnchor(this.column, this.row, this.label);
  final int column, row;
  final String label;

  Offset translation(Rect bounds, Rect target) => Offset(
    target.left - bounds.left + (target.width - bounds.width) * column / 2,
    target.top - bounds.top + (target.height - bounds.height) * row / 2,
  );
}

enum SelectionAxis {
  left('left', 'Left', true, 0),
  centerX('centerX', 'Center horizontally', true, 1),
  right('right', 'Right', true, 2),
  top('top', 'Top', false, 0),
  centerY('centerY', 'Center vertically', false, 1),
  bottom('bottom', 'Bottom', false, 2);

  const SelectionAxis(this.id, this.label, this.horizontal, this.indexOnAxis);
  final String id, label;
  final bool horizontal;
  final int indexOnAxis;
}

/// Fixed reading order: three columns for the nine canvas anchors, then the
/// two rows of selection operations. A fallback avoids overflow in tiny panes.
class StudioAlignmentGrid extends StatelessWidget {
  const StudioAlignmentGrid.anchors({
    super.key,
    required this.target,
    required this.onAnchor,
  }) : onAxis = null,
       selection = false;
  const StudioAlignmentGrid.selection({super.key, required this.onAxis})
    : target = 'selection',
      onAnchor = null,
      selection = true;
  final String target;
  final ValueChanged<AlignAnchor>? onAnchor;
  final ValueChanged<SelectionAxis>? onAxis;
  final bool selection;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = 6.0;
              final columns = ((constraints.maxWidth + gap) / 54).floor().clamp(
                1,
                3,
              );
              final side = math.min(
                58.0,
                (constraints.maxWidth - gap * (columns - 1)) / columns,
              );
              final size = math.max(0.0, side);
              final enabled = selection ? onAxis != null : onAnchor != null;
              Widget tile(String label, Widget glyph, VoidCallback? run) =>
                  SizedBox.square(
                    dimension: size,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      style: studioTileIconStyle(context),
                      tooltip: label,
                      onPressed: run,
                      icon: glyph,
                    ),
                  );
              Widget glyph({AlignAnchor? anchor, SelectionAxis? axis}) =>
                  ExcludeSemantics(
                    child: CustomPaint(
                      size: const Size.square(27),
                      painter: _AlignmentGlyph(
                        anchor: anchor,
                        axis: axis,
                        ink: enabled
                            ? colors.onSurface
                            : colors.onSurface.withOpacity(.38),
                        guide: enabled
                            ? colors.primary
                            : colors.onSurface.withOpacity(.28),
                      ),
                    ),
                  );
              return SizedBox(
                width: size * columns + gap * (columns - 1),
                child: Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  textDirection: TextDirection.ltr,
                  children: selection
                      ? [
                          for (final axis in SelectionAxis.values)
                            tile(
                              'Align ${axis.label} to selection',
                              glyph(axis: axis),
                              onAxis == null ? null : () => onAxis!(axis),
                            ),
                        ]
                      : [
                          for (final anchor in AlignAnchor.values)
                            tile(
                              'Align ${anchor.label} to $target',
                              glyph(anchor: anchor),
                              onAnchor == null ? null : () => onAnchor!(anchor),
                            ),
                        ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

ButtonStyle studioTileIconStyle(BuildContext context, {bool selected = false}) {
  final colors = Theme.of(context).colorScheme;
  return IconButton.styleFrom(
    minimumSize: const Size.square(44),
    tapTargetSize: MaterialTapTargetSize.padded,
    padding: const EdgeInsets.all(10),
    backgroundColor: selected
        ? colors.primaryContainer
        : colors.surfaceContainerHighest,
    disabledBackgroundColor: colors.surfaceContainer,
    foregroundColor: selected ? colors.onPrimaryContainer : colors.onSurface,
    side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
  );
}

class _AlignmentGlyph extends CustomPainter {
  const _AlignmentGlyph({
    this.anchor,
    this.axis,
    required this.ink,
    required this.guide,
  });
  final AlignAnchor? anchor;
  final SelectionAxis? axis;
  final Color ink, guide;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 28, size.height / 28);
    final line = Paint()
      ..color = guide
      ..strokeWidth = 1.45
      ..strokeCap = StrokeCap.round;
    final block = Paint()..color = ink;
    void h(double y, double start, double end) =>
        canvas.drawLine(Offset(start, y), Offset(end, y), line);
    void v(double x, double start, double end) =>
        canvas.drawLine(Offset(x, start), Offset(x, end), line);
    void box(double x, double y, double w, double h) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        const Radius.circular(1.35),
      ),
      block,
    );

    final a = anchor;
    if (a != null) {
      final x = [5.5, 9.5, 13.5][a.column];
      final y = [5.5, 9.5, 13.5][a.row];
      if (a.column != 1) {
        v(a.column == 0 ? 3 : 25, 3, 25);
      } else {
        if (a.row != 0) v(14, 3, y - 2);
        if (a.row != 2) v(14, y + 11, 25);
      }
      if (a.row != 1) {
        h(a.row == 0 ? 3 : 25, 3, 25);
      } else {
        if (a.column != 0) h(14, 3, x - 2);
        if (a.column != 2) h(14, x + 11, 25);
      }
      box(x, y, 9, 9);
    } else if (axis != null) {
      final a = axis!;
      final i = a.indexOnAxis;
      if (a.horizontal) {
        v([3.0, 14.0, 25.0][i], 3, 25);
        box([5.5, 9.5, 13.5][i], 5.5, 9, 6.5);
        box([5.5, 6.0, 6.5][i], 15.5, 16, 6.5);
      } else {
        h([3.0, 14.0, 25.0][i], 3, 25);
        box(5.5, [5.5, 6.0, 6.5][i], 6.5, 16);
        box(15.5, [5.5, 9.5, 13.5][i], 6.5, 9);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AlignmentGlyph old) =>
      anchor != old.anchor ||
      axis != old.axis ||
      ink != old.ink ||
      guide != old.guide;
}
