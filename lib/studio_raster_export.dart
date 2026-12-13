import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

const studioExportMaxEdge = 8192;
const studioExportDefaultPixels = 20000000;
const studioExportLargePixels = 40000000;

/// PNG can be encoded a strip at a time. JPEG, WebP and PDF still go
/// through codecs that may allocate a second, full-resolution bitmap.
bool supportsLargeStudioOutput(String format) =>
    const {'PNG', 'SVG ARTWORK', 'SVG VECTOR'}.contains(format.toUpperCase());

int studioOutputPixelLimit(String format) => supportsLargeStudioOutput(format)
    ? studioExportLargePixels
    : studioExportDefaultPixels;

bool validStudioOutput(int width, int height, {String format = 'JPG'}) =>
    width > 0 &&
    height > 0 &&
    width <= studioExportMaxEdge &&
    height <= studioExportMaxEdge &&
    width * height <= studioOutputPixelLimit(format);

({int width, int height}) fitStudioOutput(
  int width,
  int height,
  String format,
) {
  if (width < 1 || height < 1) return (width: 0, height: 0);
  final scale = math.min(
    1.0,
    math.min(
      studioExportMaxEdge / math.max(width, height),
      math.sqrt(studioOutputPixelLimit(format) / (width * height)),
    ),
  );
  return (
    width: math.max(1, (width * scale).floor()),
    height: math.max(1, (height * scale).floor()),
  );
}

const _singleBitmapMaxEdge = 4096;
const _singleBitmapMaxPixels = 8000000;

/// Records the full composition in document coordinates and rasterizes it in
/// small tiles. The PNG writer retains one scan strip and the compressed bytes,
/// not a second full-resolution RGBA bitmap.
Future<Uint8List> renderStudioPng(
  int width,
  int height,
  void Function(ui.Canvas canvas) draw, {
  int halo = 32,
  bool forceTiled = false,
}) async {
  if (!validStudioOutput(width, height, format: 'PNG')) {
    throw const FormatException('Output exceeds the PNG size limit');
  }
  final bounds = ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, bounds);
  try {
    draw(canvas);
  } catch (_) {
    recorder.endRecording().dispose();
    rethrow;
  }
  final picture = recorder.endRecording();
  try {
    if (!forceTiled &&
        width <= _singleBitmapMaxEdge &&
        height <= _singleBitmapMaxEdge &&
        width * height <= _singleBitmapMaxPixels) {
      ui.Image? raster;
      try {
        raster = await picture.toImage(width, height);
        final data = await raster.toByteData(format: ui.ImageByteFormat.png);
        if (data != null) {
          return data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
        }
      } on StateError {
        // A renderer/driver can reject even a nominally safe texture.
        // The same picture can be retried without that large allocation.
      } on Exception {
        // Retry using the bounded tile path below.
      } finally {
        raster?.dispose();
      }
    }

    const tileWidth = 1536;
    const tileHeight = 384;
    final padding = halo.clamp(0, 1024).toInt();
    final png = _StripPng(width, height);
    final rowBytes = width * 4;
    final stripe = Uint8List(rowBytes * math.min(tileHeight, height));
    try {
      for (var top = 0; top < height; top += tileHeight) {
        final rows = math.min(tileHeight, height - top);
        for (var left = 0; left < width; left += tileWidth) {
          final cols = math.min(tileWidth, width - left);
          final startX = math.max(0, left - padding);
          final startY = math.max(0, top - padding);
          final rasterWidth = math.min(width, left + cols + padding) - startX;
          final rasterHeight = math.min(height, top + rows + padding) - startY;
          final tileRecorder = ui.PictureRecorder();
          final tileCanvas = ui.Canvas(tileRecorder);
          tileCanvas.translate(-startX.toDouble(), -startY.toDouble());
          tileCanvas.drawPicture(picture);
          final tile = tileRecorder.endRecording();
          ui.Image? raster;
          try {
            raster = await tile.toImage(rasterWidth, rasterHeight);
            final bytes = await raster.toByteData(
              format: ui.ImageByteFormat.rawStraightRgba,
            );
            if (bytes == null) throw StateError('Renderer returned no tile');
            final tileBytes = bytes.buffer.asUint8List(
              bytes.offsetInBytes,
              bytes.lengthInBytes,
            );
            final sourceLeft = (left - startX) * 4;
            for (var y = 0; y < rows; y++) {
              final src = (top - startY + y) * rasterWidth * 4 + sourceLeft;
              final dst = y * rowBytes + left * 4;
              stripe.setRange(dst, dst + cols * 4, tileBytes, src);
            }
          } finally {
            raster?.dispose();
            tile.dispose();
          }
        }
        png.addRows(stripe, rows);
      }
      return png.finish();
    } finally {
      png.close();
    }
  } finally {
    picture.dispose();
  }
}

class _StripPng {
  _StripPng(this.width, int height) : _scanline = Uint8List(width * 4 + 1) {
    _out.add(const [137, 80, 78, 71, 13, 10, 26, 10]);
    final ihdr = ByteData(13)
      ..setUint32(0, width)
      ..setUint32(4, height)
      ..setUint8(8, 8)
      ..setUint8(9, 6);
    _chunk(_ihdr, ihdr.buffer.asUint8List());
    _deflate = ZLibEncoder(level: 3)
        .startChunkedConversion(_DeflateSink((bytes) => _chunk(_idat, bytes)));
    _scanline[0] = 1; // PNG Sub filtering, four bytes per RGBA pixel.
  }

  static const _ihdr = [73, 72, 68, 82];
  static const _idat = [73, 68, 65, 84];
  static const _iend = [73, 69, 78, 68];
  static final _crcTable = Uint32List.fromList(
    List.generate(256, (index) {
      var crc = index;
      for (var bit = 0; bit < 8; bit++) {
        crc = (crc & 1) == 0 ? crc >>> 1 : (crc >>> 1) ^ 0xedb88320;
      }
      return crc;
    }),
  );

  final int width;
  final Uint8List _scanline;
  final _out = BytesBuilder(copy: false);
  late final Sink<List<int>> _deflate;
  bool _closed = false;

  void _chunk(List<int> type, List<int> data) {
    final header = ByteData(8)..setUint32(0, data.length);
    for (var i = 0; i < 4; i++) {
      header.setUint8(4 + i, type[i]);
    }
    var crc = 0xffffffff;
    for (final byte in type) {
      crc = _crcTable[(crc ^ byte) & 255] ^ (crc >>> 8);
    }
    for (final byte in data) {
      crc = _crcTable[(crc ^ byte) & 255] ^ (crc >>> 8);
    }
    final checksum = ByteData(4)..setUint32(0, crc ^ 0xffffffff);
    _out
      ..add(header.buffer.asUint8List())
      ..add(data)
      ..add(checksum.buffer.asUint8List());
  }

  void addRows(Uint8List rgba, int rows) {
    final bytes = width * 4;
    for (var y = 0; y < rows; y++) {
      final row = y * bytes;
      _scanline.setRange(1, 5, rgba, row);
      for (var x = 4; x < bytes; x++) {
        _scanline[x + 1] = (rgba[row + x] - rgba[row + x - 4]) & 255;
      }
      _deflate.add(_scanline);
    }
  }

  Uint8List finish() {
    close();
    _chunk(_iend, const []);
    return _out.takeBytes();
  }

  void close() {
    if (!_closed) {
      _closed = true;
      _deflate.close();
    }
  }
}

class _DeflateSink extends ByteConversionSink {
  _DeflateSink(this.onBytes);
  final void Function(List<int>) onBytes;
  @override
  void add(List<int> chunk) {
    if (chunk.isNotEmpty) onBytes(chunk);
  }

  @override
  void close() {}
}
