import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'model.dart';

typedef DrawPixelGlyph = void Function(Paint paint, Offset position);

bool usesPixelOrnaments(Layer layer) =>
    layer.type == 'text' &&
    ((layer.curve.abs() < 1 && layer.option('curveMode', 'Arc') != 'Circle') ||
        layer.text.contains('\n')) &&
    const ['Underline', 'Overline', 'Both']
        .contains(layer.option('pxOrnament', 'None')) &&
    layer.number('pxOrnamentOpacity', 1, 0, 1) > 0;

void drawPixelOrnaments(Canvas canvas, Layer layer, TextPainter text) {
  if (!usesPixelOrnaments(layer)) return;
  final style = layer.option('pxOrnamentStyle', 'Solid');
  final position = layer.option('pxOrnament', 'None');
  final width = layer.number('pxOrnamentWidth', 2, 1, 24);
  final offset = layer.number('pxOrnamentOffset', 4, -40, 80);
  final inset = layer.number('pxOrnamentInset', 0, 0, .45);
  final tint = Color(layer.color('pxOrnamentColor', 0xffffffff));
  final paint = Paint()
    ..color = tint
        .withOpacity(tint.opacity * layer.number('pxOrnamentOpacity', 1, 0, 1))
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  for (final line in text.computeLineMetrics()) {
    if (line.width <= 0) continue;
    final x1 = line.left - text.width / 2 + line.width * inset;
    final x2 = line.left - text.width / 2 + line.width * (1 - inset);
    final baseline = line.baseline - text.height / 2;
    void at(double y) {
      final length = x2 - x1;
      final step = math.max(4 * width, length / 256);
      switch (style) {
        case 'Dot':
          final fill = Paint()..color = paint.color;
          for (var x = x1; x <= x2; x += step) {
            canvas.drawCircle(Offset(x, y), width / 2, fill);
          }
          break;
        case 'Dash':
          for (var x = x1; x < x2; x += step) {
            canvas.drawLine(
                Offset(x, y), Offset(math.min(x2, x + step * .55), y), paint);
          }
          break;
        case 'Wave':
          final pieces = (length / step * 2).ceil().clamp(1, 512).toInt();
          final dx = length / pieces;
          final path = Path()..moveTo(x1, y);
          for (var i = 0; i < pieces; i++) {
            final x = x1 + dx * i;
            path.quadraticBezierTo(x + dx / 2,
                y + (i.isEven ? width * 1.4 : -width * 1.4), x + dx, y);
          }
          canvas.drawPath(path, paint);
          break;
        default:
          canvas.drawLine(Offset(x1, y), Offset(x2, y), paint);
      }
    }

    if (position != 'Overline') at(baseline + offset);
    if (position != 'Underline') at(baseline - line.ascent - offset);
  }
}

List<int> pixelExtrusionDistances(int depth, int spacing, int previewStep) {
  final count = depth.clamp(0, 60).toInt();
  final step =
      math.max(spacing.clamp(1, 8).toInt(), previewStep.clamp(1, 60).toInt());
  return [for (var i = count; i > 0; i -= step) i];
}

void drawPixelExtrusion(
    Canvas canvas, Layer layer, int previewStep, DrawPixelGlyph draw) {
  final depth = layer.depth.round().clamp(0, 60).toInt();
  if (depth == 0) return;
  final degrees = layer.flag('pxDepthSeparate')
      ? layer.number('pxDepthAngle', 135, 0, 360)
      : layer.light;
  final angle = degrees * math.pi / 180;
  final taper = layer.number('pxDepthTaper', 1, .35, 1.65);
  final twist = layer.number('pxDepthTwist', 0, -45, 45) * math.pi / 180;
  final spacing = layer.number('pxDepthSpacing', 1, 1, 8).round();
  final toneStart = Color(layer.depthColor);
  final toneEnd = Color(layer.color('pxDepthEnd', 0xff000000));
  final fade = layer.number('pxDepthFade', .4, 0, 1);
  final paint = Paint();
  for (final i in pixelExtrusionDistances(depth, spacing, previewStep)) {
    final ratio = i / depth;
    paint.color = Color.lerp(toneStart, toneEnd, ratio * fade)!;
    final delta = Offset(math.cos(angle) * i, math.sin(angle) * i);
    if (taper == 1 && twist == 0) {
      draw(paint, delta);
      continue;
    }
    canvas.save();
    canvas.translate(delta.dx, delta.dy);
    canvas.rotate(twist * ratio);
    canvas.scale(1 + (taper - 1) * ratio);
    draw(paint, Offset.zero);
    canvas.restore();
  }
}

List<double> pixelFadeSamples(double exponent) => List.generate(
    9, (index) => math.pow(1 - index / 8, exponent.clamp(.25, 4)).toDouble());

void drawPixelReflection(
    Canvas canvas, Layer layer, Rect bounds, VoidCallback draw) {
  final opacity = layer.number('reflectionOpacity', .35, 0, 1);
  if (opacity <= 0 || bounds.isEmpty) return;
  final x = layer.number('pxReflectionX', 0, -400, 400);
  final stretch = layer.number('pxReflectionScale', 1, .15, 2);
  final blur = layer.number('pxReflectionBlur', 0, 0, 30);
  final tintAmount = layer.number('pxReflectionTintAmount', 0, 0, 1);
  final mirror = layer.flag('pxReflectionMirrorX');
  final exponent = layer.number('pxReflectionFadeCurve', 1, .25, 4);
  final fadeDistance = layer.number('reflectionFade', 100, 1, 600);
  final buffer = blur > 0 ? blur * 2 : 0.0;
  final layerBounds = bounds.inflate(buffer);
  final tint = Color(layer.color('pxReflectionTint', 0xffffffff));
  canvas.save();
  canvas.translate(
      x,
      bounds.bottom * (1 + stretch) +
          layer.number('reflectionOffset', 12, -200, 500));
  canvas.scale(mirror ? -1 : 1, -stretch);
  final composite = Paint()..color = Colors.white.withOpacity(opacity);
  if (blur > 0) {
    composite.imageFilter =
        ui.ImageFilter.blur(sigmaX: blur / 2, sigmaY: blur / 2);
  }
  if (tintAmount > 0) {
    composite.colorFilter = ColorFilter.mode(
        tint.withOpacity(tint.opacity * tintAmount), BlendMode.srcATop);
  }
  canvas.saveLayer(layerBounds, composite);
  draw();
  final colors = exponent == 1
      ? [Colors.white, Colors.transparent]
      : pixelFadeSamples(exponent)
          .map((alpha) => Colors.white.withOpacity(alpha))
          .toList();
  canvas.drawRect(
      layerBounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(
            Offset(0, bounds.bottom),
            Offset(0, bounds.bottom - fadeDistance),
            colors,
            List.generate(colors.length, (i) => i / (colors.length - 1))));
  canvas.restore();
  canvas.restore();
}
