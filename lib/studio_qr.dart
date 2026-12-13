import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

const studioQrRecovery = <String, int>{
  'Low': QrErrorCorrectLevel.L,
  'Medium': QrErrorCorrectLevel.M,
  'Quartile': QrErrorCorrectLevel.Q,
  'High': QrErrorCorrectLevel.H,
};

QrImage studioQrImage(String content, String recovery) => QrImage(
      QrCode.fromData(
        data: content,
        errorCorrectLevel: studioQrRecovery[recovery] ?? QrErrorCorrectLevel.M,
      ),
    );

void paintStudioQr(Canvas canvas, Rect bounds, QrImage code, int margin,
    Color ink, Color paper) {
  final quiet = margin.clamp(4, 12);
  final side = math.min(bounds.width, bounds.height);
  final square = Rect.fromCenter(center: bounds.center, width: side, height: side);
  final unit = side / (code.moduleCount + quiet * 2);
  canvas.drawRect(square, Paint()..color = paper);
  final paint = Paint()..color = ink..isAntiAlias = false;
  final path = Path();
  for (var y = 0; y < code.moduleCount; y++) {
    for (var x = 0; x < code.moduleCount;) {
      if (!code.isDark(y, x)) {
        x++;
        continue;
      }
      final start = x++;
      while (x < code.moduleCount && code.isDark(y, x)) {
        x++;
      }
      path.addRect(Rect.fromLTRB(
        square.left + (start + quiet) * unit,
        square.top + (y + quiet) * unit,
        square.left + (x + quiet) * unit,
        square.top + (y + quiet + 1) * unit,
      ));
    }
  }
  canvas.drawPath(path, paint);
}
