import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'studio_color_picker.dart';

class PaletteLabResult {
  PaletteLabResult(
    List<int> colors,
    this.selected,
    this.foreground,
    this.background,
  ) : colors = List<int>.unmodifiable(colors);
  final List<int> colors;
  final int selected, foreground, background;
}

enum PaletteHarmony {
  monochrome,
  analogous,
  complement,
  splitComplement,
  triad,
  tetrad,
  square,
}

enum PaletteRamp { linear, smooth, easeIn, easeOut }

enum PaletteMix { rgb, shortestHue, longestHue }

enum PalettePhotoMode { dominant, vibrant, light, dark }

int _opaque(int argb) => argb | 0xff000000;
double _unit(num v) => v.clamp(0.0, 1.0).toDouble();
double _hue(double v) => (v % 360 + 360) % 360;

List<int> generatePalette(
  int color,
  PaletteHarmony harmony, {
  int count = 6,
  double rotation = 0,
  double spread = 32,
  double tone = .32,
  double saturation = 1,
  double lightOffset = 0,
}) {
  final base = HSLColor.fromColor(Color(_opaque(color)));
  final size = count.clamp(2, 12).toInt();
  final offsets = switch (harmony) {
    PaletteHarmony.monochrome => [0.0],
    PaletteHarmony.analogous => [0.0, -spread, spread],
    PaletteHarmony.complement => [0.0, 180.0],
    PaletteHarmony.splitComplement => [0.0, 180 - spread, 180 + spread],
    PaletteHarmony.triad => [0.0, 120.0, 240.0],
    PaletteHarmony.tetrad => [0.0, 60.0, 180.0, 240.0],
    PaletteHarmony.square => [0.0, 90.0, 180.0, 270.0],
  };
  final levels = (size / offsets.length).ceil();
  return List.generate(size, (i) {
    final tier = i ~/ offsets.length;
    final signed = tier == 0
        ? 0.0
        : (tier.isOdd ? 1 : -1) * ((tier + 1) ~/ 2) / math.max(1, levels ~/ 2);
    final h = _hue(base.hue + offsets[i % offsets.length] + rotation);
    return base
        .withHue(h)
        .withSaturation(_unit(base.saturation * saturation))
        .withLightness(_unit(base.lightness + lightOffset + signed * tone))
        .toColor()
        .value;
  });
}

List<int> gradientPalette(
  int start,
  int end, {
  int count = 6,
  PaletteMix mix = PaletteMix.rgb,
  PaletteRamp ramp = PaletteRamp.linear,
}) {
  final a = Color(_opaque(start)), b = Color(_opaque(end));
  final ha = HSLColor.fromColor(a), hb = HSLColor.fromColor(b);
  final size = count.clamp(2, 12).toInt();
  return List.generate(size, (i) {
    if (i == 0) return a.value;
    if (i == size - 1) return b.value;
    final t = i / (size - 1);
    final x = switch (ramp) {
      PaletteRamp.linear => t,
      PaletteRamp.smooth => t * t * (3 - 2 * t),
      PaletteRamp.easeIn => t * t,
      PaletteRamp.easeOut => 1 - (1 - t) * (1 - t),
    };
    if (mix == PaletteMix.rgb) return Color.lerp(a, b, x)!.value;
    double lerp(double a, double b) => a + (b - a) * x;
    final fromHue = ha.saturation < .01 ? hb.hue : ha.hue;
    final toHue = hb.saturation < .01 ? fromHue : hb.hue;
    final shortest = (toHue - fromHue + 540) % 360 - 180;
    final delta = mix == PaletteMix.longestHue && shortest.abs() > .01
        ? (shortest > 0 ? shortest - 360 : shortest + 360)
        : shortest;
    return HSLColor.fromAHSL(
      1,
      _hue(fromHue + delta * x),
      lerp(ha.saturation, hb.saturation),
      lerp(ha.lightness, hb.lightness),
    ).toColor().value;
  });
}

double paletteContrast(int first, int second) {
  final a = Color(_opaque(first)).computeLuminance();
  final b = Color(_opaque(second)).computeLuminance();
  return (math.max(a, b) + .05) / (math.min(a, b) + .05);
}

/// Finds a nearby lightness that meets the *unrounded* ratio, or the
/// best attainable value if this background cannot reach the target.
int tunePaletteContrast(int foreground, int background, double target) {
  final fg = _opaque(foreground);
  if (paletteContrast(fg, background) >= target) return fg;
  final hsl = HSLColor.fromColor(Color(fg));
  final candidates = <({int color, double distance})>[];
  for (final limit in [0.0, 1.0]) {
    var passed = limit, failed = hsl.lightness;
    int at(double l) => hsl.withLightness(l).toColor().value;
    if (paletteContrast(at(passed), background) < target) continue;
    for (var i = 0; i < 15; i++) {
      final mid = (passed + failed) / 2;
      if (paletteContrast(at(mid), background) >= target) {
        passed = mid;
      } else {
        failed = mid;
      }
    }
    candidates.add((
      color: at(passed),
      distance: (passed - hsl.lightness).abs(),
    ));
  }
  candidates.sort((a, b) => a.distance.compareTo(b.distance));
  if (candidates.isNotEmpty) return candidates.first.color;
  return paletteContrast(0xff000000, background) >
          paletteContrast(0xffffffff, background)
      ? 0xff000000
      : 0xffffffff;
}

class _Bucket {
  int count = 0, r = 0, g = 0, b = 0;
  void add(int red, int green, int blue) {
    count++;
    r += red;
    g += green;
    b += blue;
  }

  int get color =>
      Color.fromARGB(255, r ~/ count, g ~/ count, b ~/ count).value;
}

List<int> paletteFromRgba(
  Uint8List pixels, {
  int count = 6,
  PalettePhotoMode mode = PalettePhotoMode.dominant,
  int minAlpha = 96,
  double separation = .12,
}) {
  final buckets = <int, _Bucket>{};
  for (var i = 0; i + 3 < pixels.length; i += 4) {
    if (pixels[i + 3] < minAlpha) continue;
    final r = pixels[i], g = pixels[i + 1], b = pixels[i + 2];
    final key = ((r >> 5) << 6) | ((g >> 5) << 3) | (b >> 5);
    (buckets[key] ??= _Bucket()).add(r, g, b);
  }
  double weight(_Bucket bucket) {
    final tone = HSLColor.fromColor(Color(bucket.color));
    return bucket.count *
        (switch (mode) {
          PalettePhotoMode.dominant => 1.0,
          PalettePhotoMode.vibrant => .15 + 3 * tone.saturation,
          PalettePhotoMode.light => .15 + 2 * tone.lightness,
          PalettePhotoMode.dark => .15 + 2 * (1 - tone.lightness),
        });
  }

  final sorted = buckets.entries.toList()
    ..sort((a, b) {
      final order = weight(b.value).compareTo(weight(a.value));
      return order == 0 ? a.key.compareTo(b.key) : order;
    });
  double distance(int a, int b) {
    final ar = ((a >> 16) & 255) - ((b >> 16) & 255),
        ag = ((a >> 8) & 255) - ((b >> 8) & 255),
        ab = (a & 255) - (b & 255);
    return math.sqrt((ar * ar + ag * ag + ab * ab) / 3) / 255;
  }

  final result = <int>[];
  final limit = count.clamp(2, 12).toInt();
  for (final bucket in sorted) {
    final color = bucket.value.color;
    if (result.every((c) => distance(color, c) >= separation)) {
      result.add(color);
    }
    if (result.length >= limit) break;
  }
  return result;
}

Future<Uint8List?> _decodePalettePixels(Uint8List bytes) async {
  if (bytes.lengthInBytes > 24 * 1024 * 1024) return null;
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? image;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final scale = math.min(
      1.0,
      64 / math.max(descriptor.width, descriptor.height),
    );
    codec = await descriptor.instantiateCodec(
      targetWidth: math.max(1, (descriptor.width * scale).round()),
      targetHeight: math.max(1, (descriptor.height * scale).round()),
    );
    image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    if (data == null) return null;
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

class PaletteLabDialog extends StatefulWidget {
  const PaletteLabDialog({
    super.key,
    required this.seed,
    required this.background,
    this.photoBytes,
  });
  final int seed, background;
  final Uint8List? photoBytes;
  @override
  State<PaletteLabDialog> createState() => _PaletteLabDialogState();
}

class _PaletteLabDialogState extends State<PaletteLabDialog> {
  late int seed = _opaque(widget.seed), end = _opaque(widget.background);
  late int foreground = seed, background = end;
  int count = 6, selected = 0, minAlpha = 96;
  double shift = 0,
      span = 32,
      tone = .32,
      saturation = 1,
      lightOffset = 0,
      threshold = 4.5,
      separation = .12;
  bool reverse = false;
  String pane = 'Harmony';
  PaletteHarmony harmony = PaletteHarmony.analogous;
  PaletteRamp ramp = PaletteRamp.linear;
  PaletteMix mix = PaletteMix.rgb;
  PalettePhotoMode photoMode = PalettePhotoMode.dominant;
  Uint8List? pixels;
  bool reading = false, failed = false;
  List<int> get colors {
    final value = switch (pane) {
      'Ramp' => gradientPalette(seed, end, count: count, mix: mix, ramp: ramp),
      'Contrast' => [foreground, background],
      'From photo' =>
        pixels == null
            ? <int>[]
            : paletteFromRgba(
                pixels!,
                count: count,
                mode: photoMode,
                minAlpha: minAlpha,
                separation: separation,
              ),
      _ => generatePalette(
        seed,
        harmony,
        count: count,
        rotation: shift,
        spread: span,
        tone: tone,
        saturation: saturation,
        lightOffset: lightOffset,
      ),
    };
    return reverse && pane != 'Contrast' ? value.reversed.toList() : value;
  }

  int focus(List<int> values) => values.isEmpty
      ? seed
      : values[selected.clamp(0, values.length - 1).toInt()];
  Future<void> photo() async {
    if (widget.photoBytes == null || reading || pixels != null || failed)
      return;
    setState(() => reading = true);
    try {
      final value = await _decodePalettePixels(widget.photoBytes!);
      if (mounted)
        setState(() {
          pixels = value;
          failed = value == null;
        });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  Future<void> pick(String title, int initial, ValueChanged<int> apply) async {
    final v = await showDialog<int>(
      context: context,
      builder: (_) => StudioColorDialog(title: title, initial: Color(initial)),
    );
    if (mounted && v != null) setState(() => apply(_opaque(v)));
  }

  String hex(int color) =>
      '#' + (color & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase();
  String name(Enum value) => switch (value.name) {
    'splitComplement' => 'Split complement',
    'easeIn' => 'Ease in',
    'easeOut' => 'Ease out',
    'shortestHue' => 'Short hue arc',
    'longestHue' => 'Long hue arc',
    'rgb' => 'RGB',
    _ => value.name[0].toUpperCase() + value.name.substring(1),
  };
  Widget strip<T>(
    List<T> values,
    T active,
    String Function(T) title,
    ValueChanged<T> onChoose,
  ) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.hardEdge,
    child: Row(
      children: [
        for (final value in values)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: ChoiceChip(
              label: Text(title(value)),
              selected: active == value,
              showCheckmark: false,
              onSelected: (_) => onChoose(value),
            ),
          ),
      ],
    ),
  );
  Widget slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> apply, {
    int? steps,
    bool pct = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        '$label · ' +
            (pct ? '${(value * 100).round()}%' : value.round().toString()),
      ),
      Semantics(
        label: label,
        child: Slider(
          value: value,
          min: min,
          max: max,
          divisions: steps,
          onChanged: (x) => setState(() => apply(x)),
        ),
      ),
    ],
  );
  Widget colorRow(String title, int color, ValueChanged<int> apply) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: Color(color),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
    ),
    title: Text(title),
    subtitle: Text(hex(color)),
    trailing: const Icon(Icons.colorize_outlined),
    onTap: () => pick(title, color, apply),
  );
  Widget icon(String title, IconData data, VoidCallback? action) => IconButton(
    tooltip: title,
    onPressed: action,
    icon: Icon(data),
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
  );
  @override
  Widget build(BuildContext context) {
    final values = colors, highlight = focus(values);
    final ratio = paletteContrast(foreground, background);
    return AlertDialog(
      title: const Text('Palette Lab'),
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      content: SizedBox(
        width: 410,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            strip(
              widget.photoBytes == null
                  ? const ['Harmony', 'Ramp', 'Contrast']
                  : const ['Harmony', 'Ramp', 'Contrast', 'From photo'],
              pane,
              (v) => v,
              (v) {
                setState(() {
                  pane = v;
                  selected = 0;
                });
                if (v == 'From photo') photo();
              },
            ),
            const SizedBox(height: 10),
            if (values.isNotEmpty) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.hardEdge,
                child: Row(
                  children: [
                    for (var i = 0; i < values.length; i++)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: Semantics(
                          button: true,
                          selected: i == selected,
                          label: 'Swatch ${hex(values[i])}',
                          child: Material(
                            color: Color(values[i]),
                            borderRadius: BorderRadius.circular(12),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => setState(() => selected = i),
                              child: SizedBox.square(
                                dimension: 48,
                                child: i == selected
                                    ? Icon(
                                        Icons.check,
                                        color:
                                            paletteContrast(
                                                  values[i],
                                                  0xff000000,
                                                ) >
                                                4.5
                                            ? Colors.black
                                            : Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hex(highlight),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  icon(
                    'Copy hex',
                    Icons.copy_outlined,
                    () =>
                        Clipboard.setData(ClipboardData(text: hex(highlight))),
                  ),
                  if (pane != 'Contrast')
                    icon(
                      'Reverse swatches',
                      Icons.swap_horiz,
                      () => setState(() {
                        reverse = !reverse;
                        selected = 0;
                      }),
                    ),
                  icon(
                    'Use swatch for contrast',
                    Icons.contrast,
                    () => setState(() {
                      foreground = highlight;
                      pane = 'Contrast';
                      selected = 0;
                    }),
                  ),
                ],
              ),
            ],
            if (pane != 'Contrast')
              slider(
                'Swatch count',
                count.toDouble(),
                2,
                12,
                (v) => count = v.round(),
                steps: 10,
              ),
            if (pane == 'Harmony') ...[
              colorRow('Base color', seed, (v) => seed = v),
              strip(
                PaletteHarmony.values,
                harmony,
                name,
                (v) => setState(() => harmony = v),
              ),
              slider(
                'Hue rotation',
                shift,
                -180,
                180,
                (v) => shift = v,
                steps: 360,
              ),
              if (harmony == PaletteHarmony.analogous ||
                  harmony == PaletteHarmony.splitComplement)
                slider(
                  'Harmony spread',
                  span,
                  8,
                  85,
                  (v) => span = v,
                  steps: 77,
                ),
              slider('Tone variation', tone, 0, .5, (v) => tone = v, pct: true),
              slider(
                'Saturation multiplier',
                saturation,
                0,
                2,
                (v) => saturation = v,
                pct: true,
              ),
              slider(
                'Lightness shift',
                lightOffset,
                -.4,
                .4,
                (v) => lightOffset = v,
                pct: true,
              ),
            ],
            if (pane == 'Ramp') ...[
              colorRow('Start color', seed, (v) => seed = v),
              colorRow('End color', end, (v) => end = v),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: icon(
                  'Swap ramp endpoints',
                  Icons.swap_vert,
                  () => setState(() {
                    final old = seed;
                    seed = end;
                    end = old;
                  }),
                ),
              ),
              const Text('Color mixing'),
              strip(
                PaletteMix.values,
                mix,
                name,
                (v) => setState(() => mix = v),
              ),
              const Text('Spacing curve'),
              strip(
                PaletteRamp.values,
                ramp,
                name,
                (v) => setState(() => ramp = v),
              ),
            ],
            if (pane == 'Contrast') ...[
              colorRow('Foreground', foreground, (v) => foreground = v),
              colorRow('Background', background, (v) => background = v),
              Container(
                color: Color(background),
                padding: const EdgeInsets.all(10),
                child: Text(
                  'Aa  ${ratio.toStringAsFixed(2)} : 1',
                  style: TextStyle(
                    color: Color(foreground),
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                ratio >= threshold
                    ? 'Meets selected contrast target'
                    : 'Below selected contrast target',
              ),
              strip(
                const [3.0, 4.5, 7.0],
                threshold,
                (v) => switch (v) {
                  3.0 => 'Large text AA',
                  4.5 => 'Text AA',
                  _ => 'Text AAA',
                },
                (v) => setState(() => threshold = v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  icon(
                    'Swap foreground and background',
                    Icons.swap_vert,
                    () => setState(() {
                      final old = foreground;
                      foreground = background;
                      background = old;
                    }),
                  ),
                  icon(
                    'Match contrast target',
                    Icons.auto_fix_high,
                    () => setState(
                      () => foreground = tunePaletteContrast(
                        foreground,
                        background,
                        threshold,
                      ),
                    ),
                  ),
                  icon(
                    'Choose black or white foreground',
                    Icons.tonality,
                    () => setState(
                      () => foreground = tunePaletteContrast(
                        0xff000000,
                        background,
                        21,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (pane == 'From photo') ...[
              if (reading) const LinearProgressIndicator(),
              if (failed)
                const Text(
                  'Photo could not be sampled. Try a supported image under 24 MB.',
                ),
              if (!reading && !failed && values.isEmpty)
                const Text('No swatches pass these filters.'),
              strip(
                PalettePhotoMode.values,
                photoMode,
                name,
                (v) => setState(() => photoMode = v),
              ),
              slider(
                'Minimum alpha',
                minAlpha / 255,
                0,
                1,
                (v) => minAlpha = (v * 255).round(),
                pct: true,
              ),
              slider(
                'Color separation',
                separation,
                0,
                .45,
                (v) => separation = v,
                pct: true,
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
          onPressed: values.isEmpty
              ? null
              : () => Navigator.pop(
                  context,
                  PaletteLabResult(values, highlight, foreground, background),
                ),
          child: const Text('Use palette'),
        ),
      ],
    );
  }
}
