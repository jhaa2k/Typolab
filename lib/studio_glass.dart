import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'model.dart';

const glassLooks = ['Clear', 'Frost', 'Smoked', 'Ice', 'Aurora'];

bool supportsBackdropGlass(Layer l) =>
    l.type == 'shape' &&
    !(l.shape == 'Custom path' && l.extra['pathClosed'] == false) &&
    !l.flag('svgNoFill');

bool hasBackdropGlass(Layer l) =>
    supportsBackdropGlass(l) &&
    (l.extra['glassEnabled'] is bool ? l.flag('glassEnabled') : l.glass > 0);

double glassBlurY(Layer l) =>
    l.flag('glassAxes') ? l.number('glassBlurY', l.glass, 0, 60) : l.glass;
double glassMix(Layer l) => l.number('glassMix', 1, 0, 1);
double glassSaturation(Layer l) => l.number('glassSaturation', 100, 0, 200);
double glassBrightness(Layer l) => l.number('glassBrightness', 100, 50, 150);
bool glassUsesShapeFill(Layer l) =>
    l.extra['glassUseFill'] != false && l.extra['glassEnabled'] == null ||
    l.flag('glassUseFill');
double glassTintOpacity(Layer l) =>
    l.number('glassTintOpacity', glassUsesShapeFill(l) ? .27 : .15, 0, 1);

double glassSamplePadding(Layer l) =>
    hasBackdropGlass(l) ? 1.5 * math.max(l.glass, glassBlurY(l)) + 2 : 0;

void applyGlassLook(Layer l, String look) {
  final style = switch (look) {
    'Clear' => (0.0, 0xffffffff, .10, 110.0, 100.0, .35),
    'Smoked' => (28.0, 0xff101828, .28, 76.0, 83.0, .30),
    'Ice' => (24.0, 0xffb5ecff, .19, 135.0, 103.0, .60),
    'Aurora' => (36.0, 0xffc8afff, .20, 155.0, 100.0, .64),
    _ => (20.0, 0xffffffff, .15, 112.0, 100.0, .46),
  };
  l.glass = style.$1;
  l.extra.removeWhere((k, v) => k.startsWith('glass'));
  l.extra.addAll({
    'glassEnabled': true,
    'glassTintColor': style.$2,
    'glassTintOpacity': style.$3,
    'glassSaturation': style.$4,
    'glassBrightness': style.$5,
    'glassRimOpacity': style.$6,
    'glassShine': look == 'Clear' ? .16 : .30,
  });
}

ColorFilter? glassColorFilter(Layer l) {
  final s = glassSaturation(l) / 100, b = glassBrightness(l) / 100;
  if (s == 1 && b == 1) return null;
  final r = .2126 * (1 - s), g = .7152 * (1 - s), k = .0722 * (1 - s);
  return ColorFilter.matrix([
    (r + s) * b,
    g * b,
    k * b,
    0,
    0,
    r * b,
    (g + s) * b,
    k * b,
    0,
    0,
    r * b,
    g * b,
    (k + s) * b,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);
}

void paintGlassTint(Canvas c, Path path, Layer l) {
  c.drawPath(
    path,
    Paint()
      ..color = Color(l.color('glassTintColor', 0xffffffff))
          .withOpacity(glassTintOpacity(l)),
  );
}

void paintGlassEdge(Canvas c, Path path, Rect b, Layer l) {
  final legacy = l.extra['glassEnabled'] == null;
  final width = l.number('glassRimWidth', 2, 0, 24);
  final rim = l.number('glassRimOpacity', legacy ? 0 : .46, 0, 1);
  final shine = l.number('glassShine', 0, 0, 1);
  if (width == 0 || (rim == 0 && shine == 0)) return;
  final color = Color(l.color('glassRimColor', 0xffffffff));
  final angle = l.number('glassShineAngle', 125, 0, 360) * math.pi / 180;
  final axis = Offset(math.cos(angle), math.sin(angle));
  final span = (axis.dx.abs() * b.width + axis.dy.abs() * b.height) / 2;
  c.save();
  c.clipPath(path);
  c.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 2
      ..strokeJoin = StrokeJoin.round
      ..shader = ui.Gradient.linear(
        b.center - axis * span,
        b.center + axis * span,
        [
          color.withOpacity((rim + shine).clamp(0.0, 1.0).toDouble()),
          color.withOpacity(rim),
          color.withOpacity(rim * (1 - shine)),
        ],
        [0, .45, 1],
      ),
  );
  c.restore();
}
