import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_preview_dialog.dart';

void main() {
  for (final size in const [Size(280, 560), Size(660, 320)]) {
    testWidgets('preview editor fits and retains commands at ${size.width} x ${size.height}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      var applied = 0, compared = 0;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
        return Scaffold(body: TextButton(onPressed: () {
          showDialog<void>(context: context, builder: (_) => StudioPreviewDialog(
            title: 'Preview editor with a long title',
            preview: const ColoredBox(color: Colors.blue),
            onDismiss: () => Navigator.of(context).pop(),
            onApply: () => applied++,
            onCompare: () => compared++,
            onReset: () {},
            tabs: [for (var i = 0; i < 10; i++) ChoiceChip(label: Text('Control $i'), selected: i == 0, onSelected: (_) {})],
            controls: ListView(
              key: const ValueKey('popup-controls'),
              children: [for (var i = 0; i < 14; i++) SizedBox(height: 44, child: Text('Setting $i'))],
            ),
          ));
        }, child: const Text('Open preview')));
      })));
      await tester.tap(find.text('Open preview'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final dialog = tester.getRect(find.byKey(const ValueKey('studio-dialog-frame')));
      expect(dialog.width, lessThan(size.width));
      expect(dialog.height, lessThan(size.height * .95));
      final preview = tester.getRect(find.byKey(const ValueKey('studio-dialog-preview')));
      final controls = tester.getRect(find.byKey(const ValueKey('popup-controls')));
      expect(preview.height, greaterThan(40));
      if (size.width > size.height) {
        expect(preview.right, lessThan(controls.left));
      } else {
        expect(preview.bottom, lessThan(controls.top));
      }
      await tester.tap(find.byTooltip('Show original'));
      await tester.tap(find.byTooltip('Apply changes'));
      expect([compared, applied], [1, 1]);
      await tester.drag(find.byKey(const ValueKey('studio-dialog-tabs')), const Offset(-150, 0));
      await tester.pumpAndSettle();
      final tabs = find.byKey(const ValueKey('studio-dialog-tabs'));
      final scroll = tester.state<ScrollableState>(find.descendant(of: tabs, matching: find.byType(Scrollable)));
      expect(scroll.position.pixels, greaterThan(0));
      await tester.tap(find.byTooltip('Close Preview editor with a long title'));
      await tester.pumpAndSettle();
      expect(find.byType(StudioPreviewDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
