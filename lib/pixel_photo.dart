import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'pixel_workbench.dart' show StudioOptions;
import 'studio_color_picker.dart';

/// A local, destructive-to-output recipe. The source bytes are never mutated.
enum PixelKeyMode { off, all, connected }

enum PixelTone {
  neutral,
  negative,
  solarize,
  ink,
  redChannel,
  greenChannel,
  blueChannel,
  lumaMask,
  alphaStencil
}

class PixelPhotoRecipe {
  const PixelPhotoRecipe({
    this.keyMode = PixelKeyMode.off,
    this.keyColor = 0xff00ff00,
    this.tolerance = 38,
    this.feather = 26,
    this.spill = 0.35,
    this.sampleX,
    this.sampleY,
    this.invertKey = false,
    this.cropRatio = 0,
    this.cropX = 0.5,
    this.cropY = 0.5,
    this.trim = false,
    this.trimThreshold = 6,
    this.matte = 0xffffffff,
    this.matteOpacity = 0,
    this.tone = PixelTone.neutral,
    this.toneAmount = 1,
    this.toneThreshold = 0.5,
  });

  final PixelKeyMode keyMode;
  final int keyColor;
  final double tolerance, feather, spill;
  final double? sampleX, sampleY;
  final bool invertKey;
  final double cropRatio, cropX, cropY;
  final bool trim;
  final double trimThreshold;
  final int matte;
  final double matteOpacity;
  final PixelTone tone;
  final double toneAmount, toneThreshold;
}

class PixelPhotoJob {
  const PixelPhotoJob(this.bytes, this.recipe, {this.preview = false});
  final Uint8List bytes;
  final PixelPhotoRecipe recipe;
  final bool preview;
}

double _unit(num x) => x.clamp(0.0, 1.0).toDouble();
int _byte(num x) => x.round().clamp(0, 255).toInt();
double _luma(double r, double g, double b) =>
    0.2126 * r + 0.7152 * g + 0.0722 * b;
double _mix(double a, double b, double t) => a + (b - a) * t;

img.Image _openImage(Uint8List bytes) {
  if (bytes.length > 32 * 1024 * 1024)
    throw const FormatException('Photo exceeds 32 MB.');
  try {
    final decoder = img.findDecoderForData(bytes);
    final info = decoder?.startDecode(bytes);
    if (decoder == null ||
        info == null ||
        info.width < 1 ||
        info.height < 1 ||
        info.width * info.height > 12000000) {
      throw const FormatException(
          'Open a supported photo up to 12 megapixels.');
    }
    final frame = decoder.decodeFrame(0);
    if (frame == null) throw const FormatException('Unable to open photo.');
    return img.bakeOrientation(frame);
  } on RangeError {
    throw const FormatException('Photo data is truncated or invalid.');
  }
}

/// Called off the UI isolate by the dialog. Cropping/trim are baked only into the derived PNG.
Uint8List renderPixelPhoto(PixelPhotoJob job) {
  final o = job.recipe;
  var src = _openImage(job.bytes);
  if (job.preview && math.max(src.width, src.height) > 640) {
    src = src.width >= src.height
        ? img.copyResize(src,
            width: 640, interpolation: img.Interpolation.linear)
        : img.copyResize(src,
            height: 640, interpolation: img.Interpolation.linear);
  }
  var cw = src.width, ch = src.height;
  if (o.cropRatio > 0) {
    if (cw / ch > o.cropRatio) {
      cw = (ch * o.cropRatio).round().clamp(1, cw).toInt();
    } else {
      ch = (cw / o.cropRatio).round().clamp(1, ch).toInt();
    }
  }
  final cx = ((src.width - cw) * _unit(o.cropX)).round();
  final cy = ((src.height - ch) * _unit(o.cropY)).round();
  final kr = ((o.keyColor >> 16) & 255) / 255.0,
      kg = ((o.keyColor >> 8) & 255) / 255.0,
      kb = (o.keyColor & 255) / 255.0;
  final chroma =
      math.max(kr, math.max(kg, kb)) - math.min(kr, math.min(kg, kb));
  final channel = kr >= kg && kr >= kb
      ? 0
      : kg >= kb
          ? 1
          : 2;
  final limit = o.tolerance.clamp(0, 255).toDouble();
  final feather = o.feather.clamp(0, 255).toDouble();
  double distance(double r, double g, double b) {
    final dr = r - kr, dg = g - kg, db = b - kb;
    return math.sqrt((dr * dr + dg * dg + db * db) / 3.0) * 255;
  }

  Uint8List? visited;
  if (o.keyMode == PixelKeyMode.connected) {
    // Use full source dimensions: if a later crop trims an outer edge, the
    // connected key still follows the seed in the original photo.
    final sw = src.width, sh = src.height;
    final marks = Uint8List(sw * sh);
    // A frontier ring avoids allocating a second full frame for the queue.
    var queue = Int32List(math.min(sw * sh + 1, 4096));
    int read = 0, write = 0, count = 0;
    void push(int value) {
      if (count == queue.length) {
        final larger = Int32List(math.min(sw * sh + 1, queue.length * 2));
        for (var i = 0; i < count; i++) {
          larger[i] = queue[(read + i) % queue.length];
        }
        queue = larger;
        read = 0;
        write = count;
      }
      queue[write] = value;
      write = (write + 1) % queue.length;
      count++;
    }

    int pop() {
      final value = queue[read];
      read = (read + 1) % queue.length;
      count--;
      return value;
    }

    void enqueue(int x, int y) {
      final index = y * sw + x;
      if (marks[index] != 0) return;
      final p = src.getPixel(x, y);
      if (p.aNormalized > 0 &&
          distance(p.rNormalized.toDouble(), p.gNormalized.toDouble(),
                  p.bNormalized.toDouble()) >
              limit + feather) return;
      marks[index] = 1;
      push(index);
    }

    if (o.sampleX != null && o.sampleY != null) {
      enqueue((_unit(o.sampleX!) * (sw - 1)).round(),
          (_unit(o.sampleY!) * (sh - 1)).round());
    } else {
      for (var x = 0; x < sw; x++) {
        enqueue(x, 0);
        if (sh > 1) enqueue(x, sh - 1);
      }
      for (var y = 1; y < sh - 1; y++) {
        enqueue(0, y);
        if (sw > 1) enqueue(sw - 1, y);
      }
    }
    while (count > 0) {
      final index = pop();
      final x = index % sw, y = index ~/ sw;
      if (x > 0) enqueue(x - 1, y);
      if (x < sw - 1) enqueue(x + 1, y);
      if (y > 0) enqueue(x, y - 1);
      if (y < sh - 1) enqueue(x, y + 1);
    }
    visited = marks;
  }
  var out = img.Image(width: cw, height: ch, numChannels: 4);
  int minX = cw, minY = ch, maxX = -1, maxY = -1;
  final toneMix = _unit(o.toneAmount),
      spill = _unit(o.spill),
      toneLimit = _unit(o.toneThreshold);
  for (var y = 0; y < ch; y++) {
    for (var x = 0; x < cw; x++) {
      final sx = cx + x, sy = cy + y;
      final p = src.getPixel(sx, sy);
      var r = p.rNormalized.toDouble(),
          g = p.gNormalized.toDouble(),
          b = p.bNormalized.toDouble(),
          a = p.aNormalized.toDouble();
      if (o.keyMode != PixelKeyMode.off) {
        final d = distance(r, g, b);
        final connected = visited == null || visited[sy * src.width + sx] != 0;
        final t = connected
            ? (feather == 0
                ? (d > limit ? 1.0 : 0.0)
                : _unit((d - limit) / feather))
            : 1.0;
        final kept = t * t * (3 - 2 * t);
        a *= o.invertKey ? 1 - kept : kept;
        if (!o.invertKey && spill > 0 && chroma > .15 && a > 0) {
          final influence = (1 - _unit((d - limit) / (feather + 72))) * spill;
          if (channel == 0) r = _mix(r, math.min(r, math.max(g, b)), influence);
          if (channel == 1) g = _mix(g, math.min(g, math.max(r, b)), influence);
          if (channel == 2) b = _mix(b, math.min(b, math.max(r, g)), influence);
        }
      }
      final lum = _luma(r, g, b);
      switch (o.tone) {
        case PixelTone.neutral:
          break;
        case PixelTone.negative:
          r = _mix(r, 1 - r, toneMix);
          g = _mix(g, 1 - g, toneMix);
          b = _mix(b, 1 - b, toneMix);
          break;
        case PixelTone.solarize:
          r = _mix(r, r > toneLimit ? 1 - r : r, toneMix);
          g = _mix(g, g > toneLimit ? 1 - g : g, toneMix);
          b = _mix(b, b > toneLimit ? 1 - b : b, toneMix);
          break;
        case PixelTone.ink:
        case PixelTone.redChannel:
        case PixelTone.greenChannel:
        case PixelTone.blueChannel:
          final v = switch (o.tone) {
            PixelTone.ink => lum >= toneLimit ? 1.0 : 0.0,
            PixelTone.redChannel => r,
            PixelTone.greenChannel => g,
            _ => b,
          };
          r = _mix(r, v, toneMix);
          g = _mix(g, v, toneMix);
          b = _mix(b, v, toneMix);
          break;
        case PixelTone.lumaMask:
          a *= _mix(1, lum, toneMix);
          break;
        case PixelTone.alphaStencil:
          r = _mix(r, a, toneMix);
          g = _mix(g, a, toneMix);
          b = _mix(b, a, toneMix);
          a = _mix(a, 1, toneMix);
          break;
      }
      final alpha = _byte(a * 255);
      out.setPixelRgba(
          x, y, _byte(r * 255), _byte(g * 255), _byte(b * 255), alpha);
      if (o.trim && alpha > o.trimThreshold) {
        minX = math.min(minX, x);
        minY = math.min(minY, y);
        maxX = math.max(maxX, x);
        maxY = math.max(maxY, y);
      }
    }
  }
  if (o.trim && maxX >= 0) {
    out = img.copyCrop(out,
        x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1);
  }
  final ma = _unit(o.matteOpacity) * ((o.matte >> 24) & 255) / 255;
  if (ma > 0) {
    final mr = ((o.matte >> 16) & 255) / 255,
        mg = ((o.matte >> 8) & 255) / 255,
        mb = (o.matte & 255) / 255;
    for (final p in out) {
      final alpha = p.aNormalized.toDouble(),
          contribution = ma * (1 - alpha),
          result = alpha + contribution;
      if (result > 0 && contribution > 0) {
        p.setRgba(
            _byte((p.rNormalized * alpha + mr * contribution) / result * 255),
            _byte((p.gNormalized * alpha + mg * contribution) / result * 255),
            _byte((p.bNormalized * alpha + mb * contribution) / result * 255),
            _byte(result * 255));
      }
    }
  }
  return img.encodePng(out, level: job.preview ? 1 : 5);
}

class _Sample {
  const _Sample(this.bytes, this.x, this.y);
  final Uint8List bytes;
  final double x, y;
}

int _sampleColor(_Sample s) {
  final image = _openImage(s.bytes);
  final p = image.getPixel((_unit(s.x) * (image.width - 1)).round(),
      (_unit(s.y) * (image.height - 1)).round());
  if (p.aNormalized < .04)
    throw const FormatException('Choose a visible area of the original.');
  return 0xff000000 |
      (_byte(p.rNormalized * 255) << 16) |
      (_byte(p.gNormalized * 255) << 8) |
      _byte(p.bNormalized * 255);
}

/// Opens a focused editor; Apply pops the route with a derived PNG.
class PixelPhotoDialog extends StatefulWidget {
  const PixelPhotoDialog({super.key, required this.source});
  final Uint8List source;

  @override
  State<PixelPhotoDialog> createState() => _PixelPhotoDialogState();
}

class _PixelPhotoDialogState extends State<PixelPhotoDialog> {
  var _key = PixelKeyMode.off;
  var _tone = PixelTone.neutral;
  int _color = 0xff00ff00, _matte = 0xffffffff;
  double _tol = 38,
      _feather = 26,
      _spill = .35,
      _ratio = 0,
      _cropX = .5,
      _cropY = .5,
      _alphaFloor = 6,
      _matteOpacity = 0,
      _toneAmount = 1,
      _toneThreshold = .5;
  bool _invert = false,
      _trim = false,
      _sample = false,
      _original = false,
      _busy = false,
      _preparing = false;
  double? _sx, _sy;
  String _section = 'Erase';
  Uint8List? _originalPreview, _result;
  Size? _originalSize;
  String? _error;
  Timer? _timer;
  int _generation = 0;
  bool _processing = false;
  bool _previewAgain = false;
  PixelPhotoRecipe get _recipe => PixelPhotoRecipe(
        keyMode: _key,
        keyColor: _color,
        tolerance: _tol,
        feather: _feather,
        spill: _spill,
        sampleX: _sx,
        sampleY: _sy,
        invertKey: _invert,
        cropRatio: _ratio,
        cropX: _cropX,
        cropY: _cropY,
        trim: _trim,
        trimThreshold: _alphaFloor,
        matte: _matte,
        matteOpacity: _matteOpacity,
        tone: _tone,
        toneAmount: _toneAmount,
        toneThreshold: _toneThreshold,
      );
  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  @override
  void dispose() {
    ++_generation;
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      final data = await compute(
          renderPixelPhoto,
          PixelPhotoJob(widget.source, const PixelPhotoRecipe(),
              preview: true));
      final decoder = img.PngDecoder(), info = decoder.startDecode(data);
      if (mounted)
        setState(() {
          _originalPreview = data;
          _result = data;
          if (info != null)
            _originalSize = Size(info.width.toDouble(), info.height.toDouble());
        });
    } catch (_) {
      if (mounted)
        setState(() => _error =
            'Unable to preview this photo. Try a smaller JPEG, PNG, or WebP.');
    }
  }

  void _edit(VoidCallback action) {
    setState(action);
    ++_generation;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 130), _preview);
  }

  Future<void> _preview() async {
    if (_busy || !mounted || _originalPreview == null) return;
    if (_processing) {
      _previewAgain = true;
      return;
    }
    _processing = true;
    final token = _generation;
    try {
      final data = await compute(renderPixelPhoto,
          PixelPhotoJob(_originalPreview!, _recipe, preview: true));
      if (mounted && token == _generation && !_busy)
        setState(() {
          _result = data;
          _error = null;
        });
    } catch (_) {
      if (mounted && token == _generation && !_busy)
        setState(() => _error = 'Unable to render this preview.');
    } finally {
      _processing = false;
      if (_previewAgain && mounted && !_busy) {
        _previewAgain = false;
        unawaited(_preview());
      }
    }
  }

  Future<void> _pickAt(Offset tap, Size box) async {
    final size = _originalSize;
    if (size == null || _preparing || _busy) return;
    final fit = applyBoxFit(BoxFit.contain, size, box).destination;
    final rect = Alignment.center.inscribe(fit, Offset.zero & box);
    if (!rect.contains(tap)) return;
    final x = (tap.dx - rect.left) / rect.width,
        y = (tap.dy - rect.top) / rect.height;
    setState(() => _preparing = true);
    try {
      final color = await compute(_sampleColor, _Sample(widget.source, x, y));
      if (mounted)
        _edit(() {
          _color = color;
          _sx = x;
          _sy = y;
          if (_key == PixelKeyMode.off) _key = PixelKeyMode.connected;
          _sample = false;
          _original = false;
        });
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Tap a visible part of the original photo.');
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  Future<void> _apply() async {
    if (_busy || _originalPreview == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    ++_generation;
    _timer?.cancel();
    try {
      final bytes = await compute(
          renderPixelPhoto, PixelPhotoJob(widget.source, _recipe));
      if (mounted && ModalRoute.of(context)?.isCurrent == true)
        Navigator.pop(context, bytes);
    } catch (_) {
      if (mounted)
        setState(() {
          _busy = false;
          _error = 'Unable to generate the edited photo.';
        });
    }
  }

  Widget _slider(
          String name, double value, double max, ValueChanged<double> set,
          {int? divisions}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
                '$name · ${(max == 1 ? value * 100 : value).round()}${max == 1 ? '%' : ''}')),
        Semantics(
            label: name,
            child: Slider(
                value: value,
                max: max,
                divisions: divisions,
                onChanged: _busy ? null : (v) => _edit(() => set(v)))),
      ]);
  Future<void> _customColor(bool backing) async {
    if (_busy) return;
    final result = await showDialog<int>(
        context: context,
        builder: (_) => StudioColorDialog(
            title: backing ? 'Matte color' : 'Key color',
            initial: Color(backing ? _matte : _color)));
    if (result != null && mounted && !_busy)
      _edit(() {
        if (backing) {
          _matte = result;
          if (_matteOpacity == 0) _matteOpacity = 1;
        } else {
          _color = result;
          _sx = null;
          _sy = null;
          if (_key == PixelKeyMode.off) _key = PixelKeyMode.all;
        }
      });
  }

  Widget _swatches(bool backing) {
    const values = [
      (0xff00ff00, 'Green'),
      (0xff0000ff, 'Blue'),
      (0xffffffff, 'White'),
      (0xff000000, 'Black'),
      (0xffff0000, 'Red'),
      (0xff00ffff, 'Cyan'),
      (0xffff00ff, 'Magenta'),
      (0xffffff00, 'Yellow'),
      (0xff889499, 'Gray')
    ];
    final selected = backing ? _matte : _color;
    return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.hardEdge,
        child: Row(children: [
          IconButton(
              tooltip: 'Custom color',
              onPressed: _busy ? null : () => _customColor(backing),
              icon: const Icon(Icons.palette_outlined)),
          for (final entry in values)
            Tooltip(
                message: entry.$2,
                child: IconButton(
                    onPressed: _busy
                        ? null
                        : () => _edit(() {
                              if (backing) {
                                _matte = entry.$1;
                                if (_matteOpacity == 0) _matteOpacity = 1;
                              } else {
                                _color = entry.$1;
                                _sx = null;
                                _sy = null;
                                if (_key == PixelKeyMode.off)
                                  _key = PixelKeyMode.all;
                              }
                            }),
                    icon: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                            color: Color(entry.$1),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: selected == entry.$1
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.white54,
                                width: selected == entry.$1 ? 3 : 1))))),
        ]));
  }

  static const _tones = <PixelTone, String>{
    PixelTone.neutral: 'Original tone',
    PixelTone.negative: 'Film negative',
    PixelTone.solarize: 'Solarize',
    PixelTone.ink: 'Binary ink',
    PixelTone.redChannel: 'Red channel',
    PixelTone.greenChannel: 'Green channel',
    PixelTone.blueChannel: 'Blue channel',
    PixelTone.lumaMask: 'Luma to transparency',
    PixelTone.alphaStencil: 'Alpha stencil',
  };
  static const _ratios = [
    (0.0, 'Original'),
    (1.0, '1:1'),
    (4 / 5, '4:5'),
    (3 / 4, '3:4'),
    (9 / 16, '9:16'),
    (4 / 3, '4:3'),
    (3 / 2, '3:2'),
    (16 / 9, '16:9')
  ];

  List<Widget> _controls() => switch (_section) {
        'Erase' => [
            StudioOptions<PixelKeyMode>(
                label: 'Key coverage',
                options: PixelKeyMode.values,
                value: _key,
                display: (mode) => switch (mode) {
                      PixelKeyMode.off => 'Off',
                      PixelKeyMode.all => 'All matching',
                      PixelKeyMode.connected => 'Connected'
                    },
                changed: _busy ? null : (v) => _edit(() => _key = v)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _sample = !_sample;
                          _original = false;
                        }),
                icon: const Icon(Icons.colorize),
                label: Text(
                    _sample ? 'Cancel sampling' : 'Sample key from photo')),
            const Text(
                'Tap a swatch for an exact color. Connected mode starts at your sampled point or the photo edges.'),
            _swatches(false),
            _slider('Color tolerance', _tol, 255, (v) => _tol = v),
            _slider('Edge softness', _feather, 160, (v) => _feather = v),
            _slider('Spill suppression', _spill, 1, (v) => _spill = v),
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Invert key mask'),
                value: _invert,
                onChanged: _busy ? null : (v) => _edit(() => _invert = v)),
          ],
        'Crop' => [
            StudioOptions<double>(
                label: 'Crop aspect ratio',
                options: _ratios.map((r) => r.$1).toList(),
                value: _ratio,
                display: (value) =>
                    _ratios.firstWhere((ratio) => ratio.$1 == value).$2,
                changed: _busy ? null : (v) => _edit(() => _ratio = v)),
            if (_ratio > 0) ...[
              _slider('Horizontal framing', _cropX, 1, (v) => _cropX = v),
              _slider('Vertical framing', _cropY, 1, (v) => _cropY = v)
            ],
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Trim transparent edges'),
                value: _trim,
                onChanged: _busy ? null : (v) => _edit(() => _trim = v)),
            if (_trim)
              _slider('Trim alpha threshold', _alphaFloor, 255,
                  (v) => _alphaFloor = v),
            const Text('Trimming runs before the optional backing color.'),
          ],
        'Tone' => [
            StudioOptions<PixelTone>(
                label: 'Photo tone',
                options: PixelTone.values,
                value: _tone,
                display: (value) => _tones[value]!,
                changed: _busy ? null : (v) => _edit(() => _tone = v)),
            if (_tone != PixelTone.neutral)
              _slider('Tone strength', _toneAmount, 1, (v) => _toneAmount = v),
            if (_tone == PixelTone.solarize || _tone == PixelTone.ink)
              _slider('Tone threshold', _toneThreshold, 1,
                  (v) => _toneThreshold = v),
          ],
        _ => [
            const Text(
                'Choose a matte for removed pixels, or set opacity to zero to keep transparency.'),
            _swatches(true),
            _slider(
                'Matte opacity', _matteOpacity, 1, (v) => _matteOpacity = v),
          ],
      };

  @override
  Widget build(BuildContext context) {
    final bytes = (_sample || _original) ? _originalPreview : _result;
    final h = MediaQuery.sizeOf(context).height;
    return AlertDialog(
      title: const Text('Photo Lab'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      content: SizedBox(
          width: 460,
          height: (h * .52).clamp(90, 500).toDouble(),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Flexible(
                flex: 2,
                child: LayoutBuilder(builder: (context, b) {
                  final box = Size(b.maxWidth, b.maxHeight);
                  return ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: GestureDetector(
                        onTapDown: _sample
                            ? (d) => _pickAt(d.localPosition, box)
                            : null,
                        child: CustomPaint(
                            painter: const _Checker(),
                            child: SizedBox.expand(
                                child: bytes == null
                                    ? const Center(
                                        child: Text('Loading photo…'))
                                    : Image.memory(bytes,
                                        fit: BoxFit.contain,
                                        gaplessPlayback: true,
                                        filterQuality: FilterQuality.low))),
                      ));
                })),
            SizedBox(
                height: 48,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final section in ['Erase', 'Crop', 'Tone', 'Matte'])
                    Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                            label: Text(section),
                            selected: _section == section,
                            onSelected: _busy
                                ? null
                                : (_) => setState(() => _section = section))),
                  FilterChip(
                      label: const Text('Original'),
                      selected: _original,
                      onSelected: _busy || _sample
                          ? null
                          : (v) => setState(() => _original = v)),
                ])),
            Expanded(
                flex: 3,
                child: ListView(
                    key: ValueKey(_section),
                    padding: const EdgeInsets.fromLTRB(2, 4, 2, 10),
                    children: [
                      if (_sample)
                        const Text(
                            'Tap the original preview to sample its color.'),
                      if (_error != null)
                        Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                      ..._controls()
                    ])),
          ])),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
            onPressed:
                _busy || _preparing || _originalPreview == null ? null : _apply,
            child: Text(_busy ? 'Processing…' : 'Apply copy')),
      ],
    );
  }
}

class _Checker extends CustomPainter {
  const _Checker();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xff252930);
    canvas.drawRect(Offset.zero & size, paint);
    paint.color = const Color(0xff343943);
    const d = 10.0;
    for (var y = 0; y * d < size.height; y++) {
      for (var x = y % 2; x * d < size.width; x += 2) {
        canvas.drawRect(Rect.fromLTWH(x * d, y * d, d, d), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Checker oldDelegate) => false;
}
