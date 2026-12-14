import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

// Two small, deterministic textures keep the grain scale independent of the
// document area. One texel corresponds to one grain cell in artwork space.
const _edge = 128;
final _tiles = <bool, ui.Image>{};

ui.Image _makeTile(bool colored) {
  final random = math.Random(137);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()..isAntiAlias = false;
  for (var y = 0; y < _edge; y++) {
    for (var x = 0; x < _edge; x++) {
      final r = random.nextInt(256);
      paint.color = ui.Color.fromARGB(
        255,
        r,
        colored ? random.nextInt(256) : r,
        colored ? random.nextInt(256) : r,
      );
      canvas.drawRect(
        ui.Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
        paint,
      );
    }
  }
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(_edge, _edge);
  } finally {
    picture.dispose();
  }
}

void paintStudioFilmGrain(
  ui.Canvas canvas,
  ui.Rect artwork, {
  required double amount,
  required double size,
  required bool colored,
  double? previewZoom,
}) {
  if (amount <= 0) return;
  final tile = _tiles.putIfAbsent(colored, () => _makeTile(colored));
  final transform = Float64List.fromList([
    size,
    0,
    0,
    0,
    0,
    size,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
  ]);
  final shader = ui.ImageShader(
    tile,
    ui.TileMode.repeated,
    ui.TileMode.repeated,
    transform,
    filterQuality: previewZoom != null && size * previewZoom < 1
        ? ui.FilterQuality.medium
        : ui.FilterQuality.none,
  );
  try {
    canvas.drawRect(
      artwork,
      ui.Paint()
        ..shader = shader
        ..blendMode = ui.BlendMode.srcATop
        ..color = ui.Color.fromARGB((amount * 80).round(), 255, 255, 255),
    );
  } finally {
    shader.dispose();
  }
}
