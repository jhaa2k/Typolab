import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/project_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('backup preflight decodes a real embedded image and accepts a bundled font', () async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const ui.Color(0xff1dc97b), ui.BlendMode.src);
    final pic = recorder.endRecording();
    final image = await pic.toImage(4, 4);
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    image.dispose();
    pic.dispose();
    final project = Project()
      ..layers.add(Layer('photo', 'image', 'Cover photo', 50, 50)..asset = 'cover-1')
      ..assets['cover-1'] = base64Encode(png.buffer.asUint8List())
      ..fonts['Custom Poppins'] = base64Encode(await File(
        'assets/fonts/poppins/Poppins-Regular.ttf',
      ).readAsBytes());

    final backup = readEditableProject(encodeProjectArchive(project.encode()));
    await verifyProjectMedia(backup);
    expect(backup.encode(), project.encode());
  });

  test('backup preflight names unreadable or missing images', () async {
    final project = Project()
      ..layers.add(Layer('photo', 'image', 'Cover photo', 50, 50)..asset = 'cover-1');
    await expectLater(verifyProjectMedia(project),
      throwsA(isA<FormatException>().having((e) => e.message, 'message',
        contains('Missing embedded image: Cover photo (cover-1)'))));
    project.assets['cover-1'] = base64Encode([1, 2, 3]);
    await expectLater(verifyProjectMedia(project),
      throwsA(isA<FormatException>().having((e) => e.message, 'message',
        contains('Unreadable embedded image: Cover photo (cover-1)'))));
  });

  test('backup preflight names malformed or truncated embedded fonts', () async {
    final bytes = await File('assets/fonts/poppins/Poppins-Regular.ttf').readAsBytes();
    for (final font in ['!', base64Encode(bytes.sublist(0, 64))]) {
      final project = Project()..fonts['Holiday Headline'] = font;
      await expectLater(verifyProjectMedia(project),
        throwsA(isA<FormatException>().having((e) => e.message, 'message',
          contains('Unreadable embedded font: Holiday Headline'))));
    }
  });
}
