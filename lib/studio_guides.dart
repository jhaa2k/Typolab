import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'model.dart';

/// Project-local layout aids. This painter is attached only to the editor, not export.
class StudioGuidePlan {
  StudioGuidePlan(Project project)
      : _values = Map<String, dynamic>.of(project.extra),
        size = Size(project.width.toDouble(), project.height.toDouble());
  final Map<String, dynamic> _values;
  final Size size;
  bool flag(String key) => _values['guide$key'] == true;
  double n(String key, double fallback, double min, double max) {
    final v = _values['guide$key'];
    return (v is num && v.isFinite ? v.toDouble() : fallback)
        .clamp(min, max)
        .toDouble();
  }

  bool get enabled => flag('On');
  int get color =>
      _values['guideColor'] is int ? _values['guideColor'] as int : 0xffb9f56a;
  double get insetX => n('MarginX', .08, 0, .4) * size.width;
  double get insetY => n('MarginY', .08, 0, .4) * size.height;
  final _x = <double>{}, _y = <double>{};
  ({Set<double> x, Set<double> y}) lines() {
    if (!enabled) return (x: const {}, y: const {});
    if (_x.isNotEmpty || _y.isNotEmpty) return (x: _x, y: _y);
    void x(double value) => _x.add(size.width * value);
    void y(double value) => _y.add(size.height * value);
    if (flag('Center')) {
      x(.5);
      y(.5);
    }
    if (flag('Thirds')) {
      x(1 / 3);
      x(2 / 3);
      y(1 / 3);
      y(2 / 3);
    }
    if (flag('Golden')) {
      x(.381966);
      x(.618034);
      y(.381966);
      y(.618034);
    }
    for (final axis in ['X', 'Y']) {
      for (final i in [1, 2]) {
        if (flag('$axis${i}On')) {
          final normalized = n('$axis$i', i == 1 ? .25 : .75, 0, 1);
          if (axis == 'X') {
            x(normalized);
          } else {
            y(normalized);
          }
        }
      }
    }
    if (flag('Margins')) {
      _x.addAll([insetX, size.width - insetX]);
      _y.addAll([insetY, size.height - insetY]);
    }
    if (flag('Columns')) {
      final count = n('ColumnCount', 4, 2, 12).round(),
          gap = n('Gutter', .02, 0, .05) * size.width;
      final width =
          math.max(0.0, (size.width - 2 * insetX - (count - 1) * gap) / count);
      if (width > 0)
        for (var i = 0; i < count; i++) {
          final start = insetX + i * (width + gap);
          _x.addAll([start, start + width]);
        }
    }
    return (x: _x, y: _y);
  }
}

class StudioGuidePainter extends CustomPainter {
  StudioGuidePainter(this.plan, this.zoom);
  final StudioGuidePlan plan;
  final double zoom;
  @override
  void paint(Canvas canvas, Size size) {
    if (!plan.enabled || !size.isFinite || size.isEmpty) return;
    final paint = Paint()
      ..color = Color(plan.color).withOpacity(
          Color(plan.color).opacity * plan.n('Opacity', .62, .1, 1))
      ..strokeWidth = plan.n('Width', 1, 1, 4)
      ..style = PaintingStyle.stroke;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    void line(Offset a, Offset b) {
      if (!plan.flag('Dash')) {
        canvas.drawLine(a, b, paint);
        return;
      }
      final d = b - a, len = d.distance;
      if (len <= 0) return;
      final unit = d / len;
      final step = math.max(11.0, len / 160);
      for (double t = 0; t < len; t += step) {
        canvas.drawLine(
            a + unit * t, a + unit * math.min(t + step * .55, len), paint);
      }
    }

    final guides = plan.lines();
    for (final x in guides.x)
      line(Offset(x * zoom, 0), Offset(x * zoom, size.height));
    for (final y in guides.y)
      line(Offset(0, y * zoom), Offset(size.width, y * zoom));
    if (plan.flag('Diagonal')) {
      line(Offset.zero, Offset(size.width, size.height));
      line(Offset(0, size.height), Offset(size.width, 0));
    }
    if (plan.flag('Baseline')) {
      final step = math.max(5.0, plan.n('BaselineStep', 32, 8, 240) * zoom);
      final y = plan.n('BaselineOffset', 0, 0, 240) * zoom % step;
      final drawnStep = step * math.max(1, (size.height / step / 96).ceil());
      for (double offset = y; offset < size.height; offset += drawnStep) {
        line(Offset(0, offset), Offset(size.width, offset));
      }
    }
    if (plan.flag('Coordinates')) {
      void label(double value, bool x) {
        final p = TextPainter(
            text: TextSpan(
                text: value.round().toString(),
                style: TextStyle(
                    color: paint.color,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    backgroundColor: const Color(0xdd181a1d))),
            textDirection: TextDirection.ltr)
          ..layout();
        final position = x
            ? Offset(
                (value * zoom + 2)
                    .clamp(0.0, math.max(0.0, size.width - p.width))
                    .toDouble(),
                2)
            : Offset(
                2,
                (value * zoom + 2)
                    .clamp(0.0, math.max(0.0, size.height - p.height))
                    .toDouble());
        p.paint(canvas, position);
        p.dispose();
      }

      for (final x in guides.x) label(x, true);
      for (final y in guides.y) label(y, false);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant StudioGuidePainter old) => true;
}
