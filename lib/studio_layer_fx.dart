import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'model.dart';
import 'optical_effects.dart';

const layerDuotoneLooks = <(String, int, int)>[
  ('Ink', 0xff101829, 0xfff3f6ff),
  ('Amber', 0xff17223b, 0xffffbf69),
  ('Iris', 0xff32175e, 0xffffbaed),
  ('Lagoon', 0xff073c44, 0xffacffe9),
];

const layerLightModes = ['Directional', 'Spotlight'];

List<double>? layerDuotoneMatrix(Layer layer) {
  if (layer.type == 'qr') return null;
  return buildDuotoneMatrix(
    layer.number('layerDuotone', 0, 0, 1),
    Color(layer.color('layerToneDark', 0xff17223b)),
    Color(layer.color('layerToneLight', 0xffffbf69)),
  );
}

bool hasLayerRelight(Layer layer) =>
    layer.type != 'qr' && layer.number('layerLight', 0, 0, 1) > 0;

/// Draw into an isolated layer, not the destination canvas: srcATop preserves
/// the original alpha, including cutouts and anti-aliased edges exactly.
void paintLayerRelight(Canvas canvas, Rect bounds, Layer layer) {
  if (bounds.isEmpty || !hasLayerRelight(layer)) return;
  final strength = layer.number('layerLight', 0, 0, 1);
  final softness = layer.number('layerLightSoftness', .7, .05, 1);
  final light = Color(layer.color('layerLightInk', 0xffffe5bc));
  final dark = Color(layer.color('layerShadeInk', 0xff2a183e));
  final lit = light.withAlpha((light.alpha * strength).round());
  final shaded = dark.withAlpha(
    (dark.alpha * strength * layer.number('layerShade', .35, 0, 1)).round(),
  );
  final ui.Shader shader;
  if (layer.option('layerLightMode', 'Directional') == 'Spotlight') {
    final origin = Offset(
      bounds.left + bounds.width * layer.number('layerLightX', .35, 0, 1),
      bounds.top + bounds.height * layer.number('layerLightY', .30, 0, 1),
    );
    final radius = math.max(bounds.width, bounds.height) *
        layer.number('layerLightRadius', .7, .1, 1.6);
    shader = ui.Gradient.radial(
      origin,
      radius,
      [lit, light.withAlpha(0), shaded],
      [0, 1 - softness * .9, 1],
    );
  } else {
    final angle = rad(layer.number('layerLightAngle', 45, 0, 360));
    final axis = Offset(math.cos(angle), math.sin(angle));
    final extent = (bounds.width * axis.dx.abs() + bounds.height * axis.dy.abs()) / 2;
    shader = ui.Gradient.linear(
      bounds.center - axis * extent,
      bounds.center + axis * extent,
      [lit, light.withAlpha(0), dark.withAlpha(0), shaded],
      [0, .5 * softness, 1 - .5 * softness, 1],
    );
  }
  canvas.drawRect(bounds, Paint()
    ..blendMode = BlendMode.srcATop
    ..shader = shader);
}
