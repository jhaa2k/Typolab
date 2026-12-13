import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart';

import 'studio_sticker_pack.dart';

/// The ID is stored in the existing sticker layer's shape field. Old projects
/// without a known ID continue through the original glyph-rendering path.
class StudioSticker {
  const StudioSticker(
    this.id,
    this.label,
    this.category,
    this.color, {
    this.glyph,
    this.dieCut = 0,
  });
  final String id;
  final String label;
  final String category;
  final Color color;
  final String? glyph;
  final int dieCut;
}

const _legacyStickers = <StudioSticker>[
  StudioSticker('sticker:spark', 'Studio spark', 'Accents', Color(0xffc3fa74)),
  StudioSticker('sticker:bolt', 'Electric bolt', 'Accents', Color(0xffffcc61)),
  StudioSticker('sticker:orbit', 'Planet orbit', 'Accents', Color(0xffaca0ff)),
  StudioSticker('sticker:flame', 'Soft flame', 'Accents', Color(0xffff795f)),
  StudioSticker('sticker:ribbon', 'Award ribbon', 'Badges', Color(0xffff9ab9)),
  StudioSticker(
    'sticker:shield',
    'Checked shield',
    'Badges',
    Color(0xff76e7c7),
  ),
  StudioSticker('sticker:burst', 'Print burst', 'Badges', Color(0xffffb072)),
  StudioSticker('sticker:label', 'Ticket label', 'Badges', Color(0xffa2b7ff)),
  StudioSticker('sticker:arrow', 'Bend arrow', 'Marks', Color(0xffdce784)),
  StudioSticker('sticker:wave', 'Wavy mark', 'Marks', Color(0xff81e1fd)),
  StudioSticker('sticker:bloom', 'Paper bloom', 'Marks', Color(0xffef9de4)),
  StudioSticker('sticker:prism', 'Cut prism', 'Marks', Color(0xff90bcff)),
];

const _decalInks = [
  Color(0xffa5e6c5),
  Color(0xffc9b7ff),
  Color(0xffffc777),
  Color(0xffa7deff),
  Color(0xffffadc8),
  Color(0xffcbe885),
  Color(0xffa6b7ff),
  Color(0xffffb69c),
];

final studioStickers = List<StudioSticker>.unmodifiable([
  ..._legacyStickers,
  for (final (index, item) in stickerPackGeometry.indexed)
    StudioSticker(
      'decal:${item.$1}',
      item.$2,
      item.$3,
      _decalInks[(index * 3 + index ~/ 8) % _decalInks.length],
      glyph: item.$4,
      dieCut: (index * 3 + index ~/ 5) % 5,
    ),
]);

final _stickersById = {
  for (final sticker in studioStickers) sticker.id: sticker,
};
StudioSticker? stickerById(String id) => _stickersById[id];

Path _decalShape(int cut) => switch (cut) {
  0 =>
    Path()..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 8, 84, 84),
        const Radius.circular(23),
      ),
    ),
  1 => Path()..addOval(const Rect.fromLTWH(7, 7, 86, 86)),
  2 =>
    Path()
      ..moveTo(20, 19)
      ..quadraticBezierTo(50, 1, 79, 19)
      ..quadraticBezierTo(99, 30, 90, 62)
      ..quadraticBezierTo(83, 88, 58, 90)
      ..quadraticBezierTo(24, 100, 11, 75)
      ..quadraticBezierTo(-1, 49, 20, 19)
      ..close(),
  3 =>
    Path()
      ..moveTo(48, 5)
      ..quadraticBezierTo(55, 5, 64, 12)
      ..lineTo(90, 32)
      ..quadraticBezierTo(97, 38, 93, 48)
      ..lineTo(80, 79)
      ..quadraticBezierTo(75, 91, 63, 91)
      ..lineTo(34, 91)
      ..quadraticBezierTo(23, 91, 18, 81)
      ..lineTo(7, 50)
      ..quadraticBezierTo(3, 38, 12, 31)
      ..lineTo(37, 11)
      ..quadraticBezierTo(43, 6, 48, 5)
      ..close(),
  _ =>
    Path()
      ..moveTo(15, 11)
      ..lineTo(83, 11)
      ..quadraticBezierTo(92, 11, 92, 21)
      ..lineTo(92, 66)
      ..lineTo(69, 92)
      ..lineTo(18, 92)
      ..quadraticBezierTo(8, 92, 8, 82)
      ..lineTo(8, 20)
      ..quadraticBezierTo(8, 11, 15, 11)
      ..close(),
};

class StudioStickerPainter extends CustomPainter {
  const StudioStickerPainter(this.sticker);
  final StudioSticker sticker;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final box = (Offset.zero & size).deflate(size.shortestSide * .06);
    final cutout = stickerPath(sticker, box);
    canvas.drawPath(
      cutout.shift(Offset(0, box.height * .04)),
      Paint()..color = const Color(0x55000000),
    );
    drawStickerBorder(canvas, cutout, box.shortestSide);
    canvas.drawPath(cutout, Paint()..color = sticker.color);
    drawStickerDetails(canvas, sticker, box);
  }

  @override
  bool shouldRepaint(covariant StudioStickerPainter oldDelegate) =>
      oldDelegate.sticker != sticker;
}

Path _poly(List<Offset> points) => Path()..addPolygon(points, true);

Path _shape(String id) {
  switch (id) {
    case 'sticker:spark':
      return Path()
        ..moveTo(48, 5)
        ..quadraticBezierTo(53, 6, 55, 19)
        ..quadraticBezierTo(61, 40, 82, 44)
        ..quadraticBezierTo(97, 46, 92, 53)
        ..quadraticBezierTo(89, 56, 79, 58)
        ..quadraticBezierTo(58, 64, 54, 85)
        ..quadraticBezierTo(50, 101, 44, 92)
        ..quadraticBezierTo(42, 89, 40, 80)
        ..quadraticBezierTo(35, 63, 15, 58)
        ..quadraticBezierTo(1, 55, 7, 48)
        ..quadraticBezierTo(11, 45, 21, 43)
        ..quadraticBezierTo(39, 37, 43, 17)
        ..quadraticBezierTo(46, 6, 48, 5)
        ..close();
    case 'sticker:bolt':
      return _poly(const [
        Offset(52, 6),
        Offset(83, 6),
        Offset(62, 38),
        Offset(87, 38),
        Offset(42, 94),
        Offset(36, 93),
        Offset(44, 57),
        Offset(18, 57),
      ]);
    case 'sticker:orbit':
      final ring = Path()
        ..moveTo(13, 57)
        ..cubicTo(-12, 79, 4, 91, 41, 78)
        ..cubicTo(63, 70, 92, 51, 97, 40)
        ..cubicTo(105, 24, 91, 23, 78, 29)
        ..lineTo(80, 37)
        ..cubicTo(93, 34, 91, 39, 83, 45)
        ..cubicTo(63, 62, 31, 75, 15, 74)
        ..quadraticBezierTo(7, 74, 20, 65)
        ..close();
      return Path.combine(
        PathOperation.union,
        Path()..addOval(const Rect.fromLTRB(18, 18, 82, 82)),
        ring,
      );
    case 'sticker:flame':
      return Path()
        ..moveTo(54, 6)
        ..cubicTo(61, 30, 87, 35, 87, 63)
        ..cubicTo(87, 84, 70, 94, 50, 94)
        ..cubicTo(28, 94, 13, 80, 13, 61)
        ..cubicTo(13, 46, 24, 34, 31, 29)
        ..quadraticBezierTo(30, 52, 42, 49)
        ..cubicTo(53, 47, 39, 24, 54, 6)
        ..close();
    case 'sticker:ribbon':
      final tails = Path()
        ..moveTo(28, 50)
        ..lineTo(13, 86)
        ..lineTo(32, 83)
        ..lineTo(41, 95)
        ..lineTo(50, 73)
        ..lineTo(61, 95)
        ..lineTo(70, 83)
        ..lineTo(88, 85)
        ..lineTo(74, 49)
        ..close();
      return Path.combine(
        PathOperation.union,
        Path()..addOval(const Rect.fromLTRB(20, 5, 80, 65)),
        tails,
      );
    case 'sticker:shield':
      return Path()
        ..moveTo(50, 8)
        ..cubicTo(65, 18, 77, 19, 86, 19)
        ..lineTo(86, 47)
        ..cubicTo(86, 69, 76, 82, 50, 93)
        ..cubicTo(24, 82, 14, 69, 14, 47)
        ..lineTo(14, 19)
        ..cubicTo(23, 19, 35, 18, 50, 8)
        ..close();
    case 'sticker:burst':
      return _poly(const [
        Offset(50, 5),
        Offset(60, 24),
        Offset(81, 16),
        Offset(77, 38),
        Offset(96, 50),
        Offset(77, 61),
        Offset(82, 83),
        Offset(61, 78),
        Offset(50, 96),
        Offset(38, 78),
        Offset(17, 83),
        Offset(22, 62),
        Offset(4, 50),
        Offset(22, 39),
        Offset(17, 17),
        Offset(39, 24),
      ]);
    case 'sticker:label':
      return Path()
        ..moveTo(12, 21)
        ..lineTo(88, 21)
        ..quadraticBezierTo(93, 21, 93, 28)
        ..lineTo(93, 39)
        ..cubicTo(77, 39, 77, 61, 93, 61)
        ..lineTo(93, 72)
        ..quadraticBezierTo(93, 79, 88, 79)
        ..lineTo(12, 79)
        ..quadraticBezierTo(7, 79, 7, 72)
        ..lineTo(7, 61)
        ..cubicTo(23, 61, 23, 39, 7, 39)
        ..lineTo(7, 28)
        ..quadraticBezierTo(7, 21, 12, 21)
        ..close();
    case 'sticker:arrow':
      return Path()
        ..moveTo(8, 77)
        ..cubicTo(10, 51, 22, 25, 60, 25)
        ..lineTo(60, 9)
        ..quadraticBezierTo(60, 5, 65, 8)
        ..lineTo(95, 36)
        ..quadraticBezierTo(99, 41, 94, 45)
        ..lineTo(64, 68)
        ..quadraticBezierTo(60, 72, 60, 67)
        ..lineTo(60, 52)
        ..cubicTo(35, 52, 23, 65, 16, 83)
        ..quadraticBezierTo(9, 91, 8, 77)
        ..close();
    case 'sticker:wave':
      return Path()
        ..moveTo(8, 55)
        ..cubicTo(26, 14, 42, 16, 56, 49)
        ..cubicTo(63, 68, 72, 63, 83, 45)
        ..cubicTo(89, 36, 99, 43, 93, 53)
        ..cubicTo(75, 84, 54, 86, 44, 60)
        ..cubicTo(34, 37, 28, 39, 20, 62)
        ..cubicTo(15, 73, 3, 67, 8, 55)
        ..close();
    case 'sticker:bloom':
      return Path()
        ..moveTo(50, 22)
        ..cubicTo(54, 0, 84, 6, 78, 31)
        ..cubicTo(105, 26, 108, 58, 82, 65)
        ..cubicTo(91, 91, 61, 102, 50, 78)
        ..cubicTo(37, 101, 10, 89, 19, 65)
        ..cubicTo(-7, 57, -3, 27, 24, 31)
        ..cubicTo(18, 6, 46, 0, 50, 22)
        ..close();
    case 'sticker:prism':
      return _poly(const [
        Offset(50, 8),
        Offset(91, 37),
        Offset(77, 75),
        Offset(50, 93),
        Offset(23, 75),
        Offset(9, 37),
      ]);
  }
  return Path();
}

Matrix4 _matrix(Rect rect) {
  final side = rect.shortestSide;
  return Matrix4.identity()
    ..translate(rect.center.dx - side / 2, rect.center.dy - side / 2)
    ..scale(side / 100, side / 100);
}

final _silhouettes = {
  for (final s in studioStickers)
    s.id: s.glyph == null ? _shape(s.id) : _decalShape(s.dieCut),
};
final _decalGlyphs = <String, Path>{};

Path stickerPath(StudioSticker sticker, Rect rect) =>
    _silhouettes[sticker.id]!.transform(_matrix(rect).storage);

void drawStickerBorder(Canvas canvas, Path outline, double size) {
  canvas.drawPath(
    outline,
    Paint()
      ..color = const Color(0xfff7f5ef)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * .075
      ..strokeJoin = StrokeJoin.round,
  );
}

// Contrasting ink and cream, applied only to details. Fill/gradient remains
// customizable independently; all art is original vector path data.
void drawStickerDetails(Canvas canvas, StudioSticker sticker, Rect rect) {
  canvas.save();
  canvas.clipPath(stickerPath(sticker, rect));
  canvas.transform(_matrix(rect).storage);
  final ink = Paint()..color = const Color(0xc9272335);
  final light = Paint()..color = const Color(0xd9fff9e9);
  final shading = Paint()..color = const Color(0x38211b30);
  Paint pen(Paint base, [double width = 3]) => Paint()
    ..color = base.color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  if (sticker.glyph case final String glyph) {
    if (sticker.dieCut == 4) {
      canvas.drawPath(
        _poly(const [Offset(69, 92), Offset(69, 72), Offset(92, 66)]),
        shading,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(28, 23)
          ..quadraticBezierTo(37, 18, 45, 18),
        pen(light, 3.5),
      );
      canvas.drawCircle(const Offset(75, 75), 2, light);
    }
    canvas.save();
    canvas.translate(22, 22);
    canvas.scale(56 / 24);
    canvas.drawPath(
      _decalGlyphs.putIfAbsent(sticker.id, () => parseSvgPathData(glyph)),
      pen(ink, 1.8),
    );
    canvas.restore();
    canvas.restore();
    return;
  }
  switch (sticker.id) {
    case 'sticker:spark':
      canvas.drawPath(
        Path()
          ..moveTo(50, 24)
          ..quadraticBezierTo(45, 43, 27, 50),
        pen(light, 4),
      );
      canvas.drawCircle(const Offset(51, 51), 5, ink);
      break;
    case 'sticker:bolt':
      canvas.drawPath(
        Path()
          ..moveTo(54, 15)
          ..lineTo(33, 47)
          ..lineTo(51, 47),
        pen(light, 4),
      );
      canvas.drawPath(
        _poly(const [Offset(59, 45), Offset(78, 45), Offset(47, 80)]),
        shading,
      );
      break;
    case 'sticker:orbit':
      canvas.drawPath(
        Path()
          ..moveTo(13, 69)
          ..cubicTo(32, 71, 66, 58, 87, 37),
        pen(light, 4),
      );
      canvas.drawCircle(const Offset(44, 37), 7, shading);
      canvas.drawCircle(const Offset(62, 32), 3, light);
      break;
    case 'sticker:flame':
      canvas.drawPath(
        Path()
          ..moveTo(49, 83)
          ..cubicTo(34, 83, 31, 64, 42, 58)
          ..quadraticBezierTo(42, 67, 49, 67)
          ..quadraticBezierTo(57, 66, 54, 46)
          ..cubicTo(77, 65, 68, 83, 49, 83)
          ..close(),
        light,
      );
      break;
    case 'sticker:ribbon':
      canvas.drawCircle(const Offset(50, 35), 22, pen(ink, 3));
      canvas.drawPath(
        Path()
          ..moveTo(40, 37)
          ..lineTo(47, 43)
          ..lineTo(60, 29),
        pen(light, 5),
      );
      break;
    case 'sticker:shield':
      canvas.drawPath(
        Path()
          ..moveTo(33, 49)
          ..lineTo(45, 62)
          ..lineTo(67, 38),
        pen(ink, 7),
      );
      canvas.drawPath(
        Path()
          ..moveTo(27, 30)
          ..quadraticBezierTo(39, 29, 49, 23),
        pen(light, 4),
      );
      break;
    case 'sticker:burst':
      canvas.drawPath(
        Path()
          ..moveTo(33, 50)
          ..lineTo(67, 50)
          ..moveTo(50, 33)
          ..lineTo(50, 67),
        pen(ink, 6),
      );
      canvas.drawCircle(const Offset(32, 33), 3, light);
      canvas.drawCircle(const Offset(68, 67), 3, light);
      break;
    case 'sticker:label':
      canvas.drawPath(
        Path()
          ..moveTo(26, 43)
          ..lineTo(55, 43)
          ..moveTo(26, 57)
          ..lineTo(49, 57),
        pen(ink, 4),
      );
      for (final y in [32.0, 44.0, 56.0, 68.0]) {
        canvas.drawCircle(Offset(68, y), 2.5, light);
      }
      break;
    case 'sticker:arrow':
      canvas.drawPath(
        Path()
          ..moveTo(25, 55)
          ..quadraticBezierTo(38, 36, 69, 38)
          ..moveTo(69, 30)
          ..lineTo(79, 39)
          ..lineTo(69, 47),
        pen(ink, 4),
      );
      break;
    case 'sticker:wave':
      canvas.drawPath(
        Path()
          ..moveTo(17, 56)
          ..cubicTo(29, 26, 40, 33, 51, 56)
          ..cubicTo(61, 77, 73, 68, 85, 52),
        pen(light, 4),
      );
      break;
    case 'sticker:bloom':
      canvas.drawCircle(const Offset(50, 51), 15, light);
      for (final p in const [Offset(46, 48), Offset(55, 48), Offset(50, 56)]) {
        canvas.drawCircle(p, 2, ink);
      }
      break;
    case 'sticker:prism':
      canvas.drawPath(
        _poly(const [Offset(50, 10), Offset(50, 51), Offset(12, 37)]),
        light,
      );
      canvas.drawPath(
        _poly(const [
          Offset(50, 51),
          Offset(88, 37),
          Offset(76, 74),
          Offset(50, 91),
        ]),
        shading,
      );
      canvas.drawPath(
        Path()
          ..moveTo(12, 37)
          ..lineTo(50, 51)
          ..lineTo(88, 37)
          ..moveTo(50, 51)
          ..lineTo(50, 90),
        pen(ink, 2),
      );
      break;
  }
  canvas.restore();
}
