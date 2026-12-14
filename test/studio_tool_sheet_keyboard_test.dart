import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/studio_tool_sheet.dart';

void main() {
  testWidgets('tool menu remains scrollable above a tall landscape keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(620, 300);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var applied = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () async {
                  final choice = await showModalBottomSheet<VoidCallback>(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        viewInsets: const EdgeInsets.only(bottom: 210),
                        textScaler: TextScaler.linear(1.6),
                      ),
                      child: StudioToolSheet(
                        title: 'Add to canvas',
                        searchable: true,
                        actions: [
                          ('Photo', Icons.photo, () {}),
                          ('Text', Icons.text_fields, () => applied = true),
                        ],
                      ),
                    ),
                  );
                  choice?.call();
                },
                child: const Text('Tools'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final search = find.widgetWithText(TextField, 'Find a tool');
    await tester.ensureVisible(search);
    await tester.enterText(search, 'text');
    await tester.pumpAndSettle();
    expect(find.text('Photo'), findsNothing);
    final result = find.text('Text');
    await tester.ensureVisible(result);
    await tester.tap(result);
    await tester.pumpAndSettle();
    expect(applied, isTrue);
    expect(tester.takeException(), isNull);
  });
}
