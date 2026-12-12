import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';

enum StudioSelectionShape { rectangle, ellipse, polygon, lasso }

/// Non-destructive image-space recipe. Feather is a fraction of the short side.
class StudioAreaSelection {
  StudioAreaSelection({
    required this.shape,
    required Iterable<Offset> points,
    this.inverted = false,
    this.feather = 0,
  }) : points = List.unmodifiable(points);

  static const maxPoints = 256;
  static const maxFeather = .08;

  final StudioSelectionShape shape;
  final List<Offset> points;
  final bool inverted;
  final double feather;

  bool get usesBounds => shape == StudioSelectionShape.rectangle ||
      shape == StudioSelectionShape.ellipse;

  bool get isValid {
    if (!feather.isFinite || feather < 0 || feather > maxFeather ||
        points.length > maxPoints || points.any((p) =>
            !p.isFinite || p.dx < 0 || p.dx > 1 || p.dy < 0 || p.dy > 1)) {
      return false;
    }
    if (usesBounds) {
      return points.length == 2 &&
          (points.first.dx - points.last.dx).abs() >= .01 &&
          (points.first.dy - points.last.dy).abs() >= .01;
    }
    if (points.length < 3) return false;
    final first = points.first;
    final baseline = points.reduce((a, b) =>
        (a - first).distanceSquared > (b - first).distanceSquared ? a : b) - first;
    return points.any((p) {
      final v = p - first;
      return (baseline.dx * v.dy - baseline.dy * v.dx).abs() >= .0001;
    });
  }

  Map<String, Object> toJson() => {
    'version': 1, 'shape': shape.name, 'inverted': inverted, 'feather': feather,
    'points': points.map((p) => [p.dx, p.dy]).toList(),
  };

  static StudioAreaSelection? tryParse(Object? raw) {
    if (raw is! Map || raw['version'] != 1) return null;
    final name = raw['shape'];
    final points = raw['points'];
    final inverted = raw['inverted'];
    final feather = raw['feather'];
    if (points is! List || points.length > maxPoints ||
        inverted is! bool || feather is! num) return null;
    final shapes = StudioSelectionShape.values.where((s) => s.name == name);
    if (shapes.isEmpty) return null;
    final offsets = <Offset>[];
    for (final point in points) {
      if (point is! List || point.length != 2) return null;
      final x = point[0];
      final y = point[1];
      if (x is! num || y is! num) return null;
      offsets.add(Offset(x.toDouble(), y.toDouble()));
    }
    final recipe = StudioAreaSelection(shape: shapes.first, points: offsets,
        inverted: inverted, feather: feather.toDouble());
    return recipe.isValid ? recipe : null;
  }

  Path pathIn(Rect r, {bool closed = true}) {
    final p = Path()..fillType = PathFillType.evenOdd;
    Offset project(Offset o) => Offset(r.left + o.dx * r.width, r.top + o.dy * r.height);
    if (usesBounds) {
      if (points.length != 2) return p;
      final bounds = Rect.fromPoints(project(points.first), project(points.last));
      if (shape == StudioSelectionShape.rectangle) {
        p.addRect(bounds);
      } else {
        p.addOval(bounds);
      }
    } else if (points.isNotEmpty) {
      p.addPolygon(points.map(project).toList(), closed && points.length >= 3);
    }
    return p;
  }
}

/// Draw white alpha in an isolated layer; caller composites it using dstIn.
void paintStudioAreaSelectionMask(
    Canvas canvas, Rect localImageRect, StudioAreaSelection selection) {
  if (!selection.isValid || localImageRect.isEmpty) return;
  final sigma = localImageRect.shortestSide * selection.feather;
  final paint = Paint()..color = Colors.white;
  if (sigma >= .05) paint.maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, sigma);
  canvas.save();
  canvas.clipRect(localImageRect);
  if (selection.inverted) {
    // Complement alpha including the feather, without fading the image border.
    canvas.saveLayer(localImageRect, Paint());
    canvas.drawRect(localImageRect, Paint()..color = Colors.white);
    paint.blendMode = BlendMode.dstOut;
  }
  canvas.drawPath(selection.pathIn(localImageRect), paint);
  if (selection.inverted) canvas.restore();
  canvas.restore();
}

class StudioAreaSelectionDialog extends StatefulWidget {
  const StudioAreaSelectionDialog({super.key, required this.preview, this.initial});

  /// Caller retains ownership of the image until this dialog finishes.
  final ui.Image preview;
  final StudioAreaSelection? initial;

  @override
  State<StudioAreaSelectionDialog> createState() => _SelectionState();
}

class _SelectionState extends State<StudioAreaSelectionDialog> {
  late StudioSelectionShape _shape;
  late List<Offset> _points;
  late bool _invert;
  late double _feather;
  late bool _closed;
  List<Offset>? _beforeDrag;

  bool get _polygon => _shape == StudioSelectionShape.polygon;
  bool get _lasso => _shape == StudioSelectionShape.lasso;
  StudioAreaSelection get _recipe => StudioAreaSelection(
    shape: _shape, points: _points, inverted: _invert, feather: _feather,
  );
  bool get _ready => _beforeDrag == null && _recipe.isValid && (!_polygon || _closed);

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _shape = initial?.shape ?? StudioSelectionShape.rectangle;
    _points = [...?initial?.points];
    _invert = initial?.inverted ?? false;
    _feather = initial?.feather ?? 0;
    _closed = initial?.shape == StudioSelectionShape.polygon;
  }

  Widget _preview() => LayoutBuilder(builder: (context, constraints) {
    final source = Size(widget.preview.width.toDouble(), widget.preview.height.toDouble());
    final dest = applyBoxFit(BoxFit.contain, source, constraints.biggest).destination;
    Offset point(Offset p) => Offset(
      (p.dx / dest.width).clamp(0.0, 1.0).toDouble(),
      (p.dy / dest.height).clamp(0.0, 1.0).toDouble(),
    );
    if (dest.isEmpty) return const SizedBox.shrink();
    return Center(
      child: Semantics(
        label: 'Image selection preview',
        hint: _polygon ? 'Tap around the area to keep' : 'Drag over the area to keep',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTapUp: !_polygon ? null : (e) => setState(() {
            final p = point(e.localPosition);
            if (_closed) {
              _points = [p];
              _closed = false;
            } else if (_recipe.isValid && (p - _points.first).distance <= .035) {
              _closed = true;
            } else if (_points.length < StudioAreaSelection.maxPoints) {
              _points = [..._points, p];
            }
          }),
          onPanStart: _polygon ? null : (e) => setState(() {
            _beforeDrag = _points;
            final p = point(e.localPosition);
            _points = _lasso ? [p] : [p, p];
          }),
          onPanUpdate: _polygon ? null : (e) {
            if (_beforeDrag == null) return;
            final p = point(e.localPosition);
            if (_lasso && (_points.last - p).distance < .007) return;
            setState(() {
              _points = !_lasso ? [_points.first, p] : [
                ..._points.take(StudioAreaSelection.maxPoints - 1), p,
              ];
            });
          },
          onPanEnd: _polygon ? null : (_) => setState(() {
            if (!_recipe.isValid) _points = _beforeDrag ?? [];
            _beforeDrag = null;
          }),
          onPanCancel: _polygon ? null : () {
            if (_beforeDrag == null) return;
            setState(() {
              _points = _beforeDrag!;
              _beforeDrag = null;
            });
          },
          child: CustomPaint(
            size: dest,
            painter: _MaskPreview(widget.preview, _recipe, _ready),
          ),
        ),
      ),
    );
  });

  static const _tools = [
    ('Rectangle', Icons.crop_5_4),
    ('Ellipse', Icons.circle_outlined),
    ('Polygon', Icons.change_history),
    ('Lasso', Icons.gesture),
  ];

  Widget _controls() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Shape · ${_tools[_shape.index].$1}',
          style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final shape in StudioSelectionShape.values)
          IconButton.filledTonal(
            tooltip: _tools[shape.index].$1,
            isSelected: _shape == shape,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            icon: Icon(_tools[shape.index].$2),
            selectedIcon: Icon(_tools[shape.index].$2,
              color: Theme.of(context).colorScheme.onPrimaryContainer),
            style: IconButton.styleFrom(backgroundColor: _shape == shape
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceContainerHighest),
            onPressed: () {
              if (shape == _shape) return;
              setState(() {
                _shape = shape;
                _points = [];
                _closed = false;
                _beforeDrag = null;
              });
            },
          ),
      ]),
      const SizedBox(height: 4),
      Text(_polygon ? 'Tap at least 3 corners, then tap the check.'
          : _lasso ? 'Draw around the area and lift to close it.'
          : 'Drag across the photo to select an area.'),
      Wrap(spacing: 4, runSpacing: 4, children: [
        IconButton(
          tooltip: 'Center shape',
          onPressed: () => setState(() {
            _points = _recipe.usesBounds
                ? const [Offset(.15, .15), Offset(.85, .85)]
                : const [Offset(.5, .12), Offset(.88, .5), Offset(.5, .88), Offset(.12, .5)];
            _closed = true;
          }),
          icon: const Icon(Icons.center_focus_strong_outlined),
        ),
        if (_polygon)
          IconButton(
            tooltip: 'Close polygon',
            onPressed: !_closed && _recipe.isValid ? () => setState(() => _closed = true) : null,
            icon: const Icon(Icons.check_circle_outline),
          ),
        if (_polygon)
          IconButton(
            tooltip: 'Undo polygon point',
            onPressed: _points.isEmpty ? null : () => setState(() {
              _closed = false;
              _points = _points.sublist(0, _points.length - 1);
            }),
            icon: const Icon(Icons.undo),
          ),
        IconButton(
          tooltip: 'Clear selection',
          onPressed: _points.isEmpty ? null : () => setState(() {
            _points = [];
            _closed = false;
          }),
          icon: const Icon(Icons.deselect_outlined),
        ),
      ]),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Invert selection'),
        value: _invert,
        onChanged: (value) => setState(() => _invert = value),
      ),
      Text('Feather: ${(_feather * 100).toStringAsFixed(1)}%'),
      Slider(
        value: _feather, max: StudioAreaSelection.maxFeather, divisions: 80,
        semanticFormatterCallback: (v) => '${(v * 100).toStringAsFixed(1)} percent feather',
        onChanged: (value) => setState(() => _feather = value),
      ),
    ]),
  );

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(12),
    clipBehavior: Clip.antiAlias,
    child: SizedBox(
      width: 660, height: 610,
      child: Column(children: [
        ListTile(title: const Text('Area selection'), trailing: IconButton(
          tooltip: 'Close area selection', icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        )),
        const Divider(height: 1),
        Expanded(child: LayoutBuilder(builder: (context, constraints) =>
          constraints.maxWidth >= 530
              ? Row(children: [
                  Expanded(child: Padding(padding: const EdgeInsets.all(8), child: _preview())),
                  const VerticalDivider(width: 1),
                  Expanded(child: _controls()),
                ])
              : Column(children: [
                  Expanded(child: Padding(padding: const EdgeInsets.all(8), child: _preview())),
                  Expanded(child: _controls()),
                ]),
        )),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Align(alignment: Alignment.centerRight, child: FilledButton(
            onPressed: _ready ? () => Navigator.of(context).pop(_recipe) : null,
            child: const Text('Apply mask'),
          )),
        ),
      ]),
    ),
  );
}

class _MaskPreview extends CustomPainter {
  const _MaskPreview(this.image, this.recipe, this.showMask);

  final ui.Image image;
  final StudioAreaSelection recipe;
  final bool showMask;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    canvas.drawImageRect(image, src, rect, Paint());
    if (showMask) {
      canvas.drawRect(rect, Paint()..color = const Color(0xBB000000));
      canvas.saveLayer(rect, Paint());
      canvas.drawImageRect(image, src, rect, Paint());
      canvas.saveLayer(rect, Paint()..blendMode = BlendMode.dstIn);
      paintStudioAreaSelectionMask(canvas, rect, recipe);
      canvas.restore();
      canvas.restore();
    }
    final outline = recipe.pathIn(rect, closed: showMask);
    canvas.drawPath(outline, Paint()..color = Colors.black
      ..style = PaintingStyle.stroke..strokeWidth = 3);
    canvas.drawPath(outline, Paint()..color = Colors.white
      ..style = PaintingStyle.stroke..strokeWidth = 1.2);
    if (!showMask && recipe.shape == StudioSelectionShape.polygon) {
      for (final p in recipe.points) {
        final center = Offset(p.dx * size.width, p.dy * size.height);
        canvas.drawCircle(center, 4, Paint()..color = Colors.black);
        canvas.drawCircle(center, 2.5, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(_MaskPreview oldDelegate) => oldDelegate.image != image ||
      oldDelegate.recipe != recipe || oldDelegate.showMask != showMask;
}

