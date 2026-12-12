import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/studio_workflow_tools.dart';

void main() {
  test(
    'history jump keeps redo order and rejects an unavailable checkpoint',
    () {
      final h = History()
        ..record('a', 'b')
        ..record('b', 'c')
        ..record('c', 'd');
      expect(jumpStudioHistory(h, 'd', -4), isNull);
      expect(h.past.length, 3);
      expect(jumpStudioHistory(h, 'd', -3), 'a');
      expect(jumpStudioHistory(h, 'a', 2), 'c');
      expect(jumpStudioHistory(h, 'c', -1), 'b');
      expect(jumpStudioHistory(h, 'b', 2), 'd');
    },
  );
  test('sizing guard keeps the pixel and edge budget', () {
    expect(validStudioOutput(4096, 2160), isTrue);
    expect(validStudioOutput(7680, 4320), isFalse);
    expect(validStudioOutput(9000, 100), isFalse);
    expect(validStudioOutput(0, 1080), isFalse);
  });
  testWidgets(
    'batch option sheet fits 280 dp and returns selected format choices',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(280, 560);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      StudioBatchRecipe? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showDialog<StudioBatchRecipe>(
                    context: c,
                    builder: (_) => const StudioBatchDialog(
                      width: 1080,
                      height: 1920,
                      transparent: true,
                    ),
                  );
                },
                child: const Text('Open batch'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open batch'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Save 2 files'));
      await tester.pumpAndSettle();
      expect(result?.formats, {'PNG', 'JPG'});
      expect(result?.width, 1080);
      expect(result?.transparent, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
