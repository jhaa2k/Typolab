import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/main.dart';
import 'package:typolab/model.dart';
import 'package:typolab/project_library.dart';
import 'package:typolab/renderer.dart';
import 'package:typolab/stickers.dart';

class BackupPicker extends FilePicker {
  BackupPicker(this.file);
  final File file;
  FileType? chosenType;
  bool? requestedData;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle, String? initialDirectory, FileType type = FileType.any,
    List<String>? allowedExtensions, Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true, int compressionQuality = 30,
    bool allowMultiple = false, bool withData = false, bool withReadStream = false,
    bool lockParentWindow = false, bool readSequential = false,
  }) async {
    chosenType = type;
    requestedData = withData;
    return FilePickerResult([
      PlatformFile(name: 'My backup.tlp', path: file.path, size: file.lengthSync()),
    ]);
  }
}

void main() {
  late Directory temp;
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  setUp(() {
    temp = Directory.systemTemp.createTempSync('typolab-test-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (_) async => temp.path);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, null);
    temp.deleteSync(recursive: true);
  });

  Future<void> openEditor(WidgetTester tester, Size size, {double scale=1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await tester.pumpWidget(const TypoLab());
      await Future<void>.delayed(const Duration(milliseconds:650));
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('artboard')), findsOneWidget);
    expect(find.byKey(const ValueKey('bottom-tool-navigation')),findsOneWidget);
    expect(find.byKey(const ValueKey('inspector-quick-tabs')),findsNothing);
    expect(Theme.of(tester.element(find.byKey(const ValueKey('artboard')))).textTheme.bodyMedium?.fontFamily,'Poppins');
    expect(tester.takeException(), isNull);
  }

  testWidgets('Android-style .tlp picker checks then restores without losing the open design', (tester) async {
    final current = Project()..name = 'Keep this';
    current.layers.add(Layer('older', 'text', 'Original', 160, 160)..text = 'Do not lose');
    File('${temp.path}/typolab.json').writeAsStringSync(current.encode());
    final backup = Project()..name = 'Phone backup';
    backup.layers.add(Layer('restored', 'text', 'Editable', 160, 160)..text = 'Still editable');
    final picked = File('${temp.path}/My backup.tlp')
        ..writeAsBytesSync(encodeProjectArchive(backup.encode()));
    final fake = BackupPicker(picked);
    FilePicker.platform = fake;

    await openEditor(tester, const Size(360, 810), scale: 1.25);
    Future<void> tapText(String label) async {
      final target = find.text(label).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }
    Future<void> finishIo() async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 350)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }
    Future<void> tapWithIo(String label, Finder result) async {
      await tester.runAsync(() async {
        await tapText(label);
        final end = DateTime.now().add(const Duration(seconds: 6));
        while (result.evaluate().isEmpty && DateTime.now().isBefore(end)) {
          await tester.pump(const Duration(milliseconds: 60));
          await Future<void>.delayed(const Duration(milliseconds: 30));
        }
        await tester.pump(const Duration(milliseconds: 350));
      });
    }
    final projects = find.byKey(const ValueKey('nav-Projects'));
    await tester.ensureVisible(projects);
    await tester.tap(projects);
    await finishIo();
    await tapText('Project backups');
    await finishIo();
    await tapWithIo('Check backup', find.text('Backup check passed'));
    expect(fake.chosenType, FileType.any);
    expect(fake.requestedData, isFalse);
    expect(find.text('Backup check passed'), findsOneWidget);
    final importReady = find.byWidgetPredicate((widget) =>
        widget is OutlinedButton && widget.onPressed!=null &&
        widget.child is Row && (widget.child as Row).children.any((w) =>
          w is Flexible && w.child is ConstrainedBox &&
          (w.child as ConstrainedBox).child is Text &&
          ((w.child as ConstrainedBox).child as Text).data=='Import backup'));
    await tapWithIo('Done', importReady);
    expect(importReady, findsOneWidget);
    expect(Project.decode(File('${temp.path}/typolab.json').readAsStringSync()).name, current.name);
    await tapWithIo('Import backup', find.text('Open Phone backup?'));
    expect(find.text('Open Phone backup?'), findsOneWidget);
    await tapWithIo('Save & continue', find.descendant(of: find.byType(AppBar), matching: find.text('Phone backup')));
    final archived = await tester.runAsync(() async {
      final list = await temp.list(recursive: true).where((e)=>e.path.endsWith('.tlp') && e.path!=picked.path).toList();
      return list.map((e)=>readEditableProject(File(e.path).readAsBytesSync())).toList();
    });
    expect(archived!.single.layers.single.text, 'Do not lose');
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Phone backup')), findsOneWidget);

    // A decodable archive with damaged artwork must not replace the canvas.
    backup.layers.add(Layer('damaged', 'image', 'Vacation photo', 160, 160)..asset = 'photo-1');
    backup.assets['photo-1'] = 'AQID';
    picked.writeAsBytesSync(encodeProjectArchive(backup.encode()));
    await tapWithIo('Import backup', find.text('Could not open backup'));
    expect(find.text('Could not open backup'), findsOneWidget);
    expect(find.textContaining('Vacation photo (photo-1)'), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Phone backup')), findsOneWidget);
    expect(find.text('Save & continue'), findsNothing);
    await tapText('OK');
    await finishIo();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('text style is pasted in one undo and advanced tools leave the canvas stable', (tester) async {
    await openEditor(tester, const Size(320, 700), scale: 1.3);
    Future<void> hit(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }
    final art = find.byKey(const ValueKey('artboard'));
    Layer layer(String name) {
      final painting = tester.widgetList<CustomPaint>(
        find.descendant(of: art, matching: find.byType(CustomPaint)),
      ).map((v) => v.painter).whereType<ArtPainter>().single;
      return painting.renderer.project.layers.singleWhere((v) => v.name == name);
    }
    final previewSize = tester.getSize(art);
    final originalCaption = layer('Caption');
    final originalSize = originalCaption.size;
    final headlineSize = layer('Headline').size;
    await hit(find.text('Headline').last);
    await hit(find.byKey(const ValueKey('nav-Text')));
    final copy = find.byTooltip('Copy text style');
    final paste = find.byTooltip('Paste text style');
    expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Paste text style')).onPressed, isNull);
    await hit(copy);
    await hit(find.byKey(const ValueKey('nav-Layers')));
    await hit(find.text('Caption').last);
    await hit(find.byKey(const ValueKey('nav-Text')));
    await hit(paste);
    expect(layer('Caption').size, headlineSize);
    expect(layer('Caption').fill, layer('Headline').fill);
    expect(layer('Caption').text, originalCaption.text);
    expect(layer('Caption').x, originalCaption.x);
    expect(layer('Caption').y, originalCaption.y);
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(layer('Caption').size, originalSize);
    const curvedKey = ValueKey('Text-Curved text');
    expect(find.byKey(curvedKey), findsOneWidget);
    await hit(find.byKey(curvedKey));
    expect(find.byKey(const ValueKey('Text-Curved text-controls')), findsOneWidget);
    expect(tester.getSize(art), previewSize);
    await hit(find.byKey(curvedKey));
    expect(find.byKey(const ValueKey('Text-Curved text-controls')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Add glass shape, apply preset, and reveal separate blur controls at 280dp', (tester) async {
    await openEditor(tester,const Size(280,700),scale:1.6);
    await tester.tap(find.byTooltip('Add object'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField,'Find a tool'),'glass shape');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Glass shape'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('FX-Backdrop glass-controls')),findsOneWidget);
    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile,'Enable backdrop glass')).value,isTrue);
    final presets=find.text('Glass presets');
    await tester.ensureVisible(presets);
    await tester.tap(presets);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ice'));
    await tester.pumpAndSettle();
    final axes=find.text('Separate blur axes');
    await tester.ensureVisible(axes);
    await tester.tap(axes);
    await tester.pumpAndSettle();
    expect(find.text('Horizontal blur'),findsOneWidget);
    expect(find.text('Vertical blur'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Shape stroke has one width and corner controls live in Objects', (tester) async {
    await openEditor(tester,const Size(300,700),scale:1.6);
    await tester.tap(find.byTooltip('Add object'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField,'Find a tool'),'glass shape');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Glass shape'));
    await tester.pumpAndSettle();
    Future<void> select(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }
    await select(find.byKey(const ValueKey('nav-Style')));
    expect(find.text('Stroke pattern'),findsNothing);
    expect(find.text('Gradient stroke'),findsNothing);
    await select(find.text('Stroke & outline'));
    await select(find.text('Gradient outline'));
    expect(find.text('Width'),findsOneWidget);
    expect(find.text('Start color'),findsOneWidget);
    expect(find.text('End color'),findsOneWidget);
    expect(find.text('Corner radius'),findsNothing);
    await select(find.byKey(const ValueKey('nav-Objects')));
    await select(find.text('Shape geometry'));
    expect(find.text('Corner radius'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Canvas taps toggle a layer in multi-select without moving it', (tester) async {
    final p=Project()..width=200..height=200;
    p.layers=[Layer('tap-shape','shape','Circle',100,100)..shape='Circle'..w=100..h=100];
    File('${temp.path}/typolab.json').writeAsStringSync(p.encode());
    await openEditor(tester,const Size(300,670),scale:1.4);
    await tester.tap(find.byTooltip('Multi-select'));
    await tester.pumpAndSettle();
    final center=tester.getCenter(find.byKey(const ValueKey('canvas-gestures')));
    for(final count in [1,0,1]){
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(find.text('$count selected'),findsOneWidget);
    }
    final undo=tester.widget<IconButton>(find.byKey(const ValueKey('editor-undo')));
    expect(undo.onPressed,isNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Layer search stays visible after panel remount and resets in one tap', (tester) async {
    await openEditor(tester,const Size(300,670),scale:1.5);
    final search=find.widgetWithText(TextField,'Search layers');
    await tester.enterText(search,'no such layer');
    await tester.pumpAndSettle();
    expect(find.text('No layers match this search or filter.'),findsOneWidget);
    await tester.tap(find.byTooltip('Hide inspector'));
    await tester.pumpAndSettle();
    final layers=find.byKey(const ValueKey('nav-Layers'));
    await tester.ensureVisible(layers);
    await tester.tap(layers);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text,'no such layer');
    final reset=find.text('Reset search & filter');
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text,isEmpty);
    expect(find.text('Caption'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Save & continue preserves an editable project before opening a blank canvas', (tester) async {
    await openEditor(tester,const Size(300,700),scale:1.45);
    final setup=find.byKey(const ValueKey('nav-Setup'));
    await tester.ensureVisible(setup);
    await tester.tap(setup);
    await tester.pumpAndSettle();
    final project=find.text('Project');
    await tester.ensureVisible(project);
    await tester.tap(project);
    await tester.pumpAndSettle();
    final fork=find.text('New');
    await tester.ensureVisible(fork);
    await tester.tap(fork);
    await tester.pumpAndSettle();
    final save=find.text('Save & continue');
    await tester.ensureVisible(save);
    await tester.runAsync(() async {
      await tester.tap(save);
      await tester.pump();
      final watch=Stopwatch()..start();
      while(find.text('New design').evaluate().isEmpty&&watch.elapsed<const Duration(seconds:8)){
        await tester.pump(const Duration(milliseconds:100));
        await Future<void>.delayed(const Duration(milliseconds:30));
      }
    });
    expect(find.descendant(of:find.byType(AppBar),matching:find.text('New design')),findsOneWidget);
    final dir=Directory('${temp.path}/projects');
    final backups=dir.listSync().whereType<File>().where((e)=>e.path.endsWith('.tlp'));
    final restored=Project.decode(decodeProjectArchive(backups.single.readAsBytesSync()));
    expect(restored.layers.map((e)=>e.name),containsAll(['Headline','Caption']));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Style last tile spans the inspector and opens 3D typography', (tester) async {
    await openEditor(tester,const Size(360,810));
    await tester.tap(find.text('Headline').last);
    await tester.pumpAndSettle();
    final style=find.byKey(const ValueKey('nav-Style'));
    await tester.ensureVisible(style);
    await tester.tap(style);
    await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('Style-3D typography'));
    final grid=find.ancestor(of:tile,matching:find.byType(PropertyGrid)).first;
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(tester.getSize(tile).width,closeTo(tester.getSize(grid).width,.1));
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('Style-3D typography-controls')),findsOneWidget);
    expect(find.text('Extrusion depth'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Move uses compact icon-only alignment at narrow width', (tester) async {
    await openEditor(tester,const Size(280,620),scale:1.6);
    final move=find.byKey(const ValueKey('nav-Move'));
    await tester.ensureVisible(move);
    await tester.tap(move);
    await tester.pumpAndSettle();
    final align=find.byTooltip('Align Center on both axes to canvas');
    expect(align,findsOneWidget);
    expect(find.text('Center X'),findsNothing);
    await tester.ensureVisible(align);
    await tester.tap(align);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(find.byKey(const ValueKey('editor-undo'))).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pinned selection controls open without first touching a layer at 280dp', (tester) async {
    await openEditor(tester,const Size(280,640),scale:1.6);
    final bar=find.byKey(const ValueKey('layer-selection'));
    final menu=find.byTooltip('Selection actions');
    expect(bar.hitTestable(),findsOneWidget);
    expect(menu.hitTestable(),findsOneWidget);
    expect(find.text('Select'),findsOneWidget);
    Future<void> choose(String label) async {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      final item=find.text(label);
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
    }
    await choose('Select all layers');
    expect(find.text('2 selected'),findsOneWidget);
    await choose('Lock selected layers');
    expect(find.byTooltip('Locked'),findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Locked'),findsNothing);
    await choose('Clear selection');
    expect(find.text('0 selected'),findsOneWidget);
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(menu.hitTestable(),findsOneWidget);
    expect(find.byTooltip('Layer actions'),findsNWidgets(2));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('selection menu selects only matching layers without entering multi-select', (tester) async {
    await openEditor(tester,const Size(320,680));
    final search=find.widgetWithText(TextField,'Search layers');
    await tester.enterText(search,'Caption');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Selection actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select matching layers'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'),findsOneWidget);
    await tester.tap(find.byTooltip('Clear layer search'));
    await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'Caption')).selected,isTrue);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'Headline')).selected,isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Quick tools searches and opens a matching inspector', (tester) async {
    await openEditor(tester,const Size(280,650),scale:1.6);
    await tester.tap(find.byKey(const ValueKey('nav-Quick')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField,'Find a tool'),'canvas size');
    await tester.pumpAndSettle();
    expect(find.text('Duplicate layer'),findsNothing);
    await tester.tap(find.text('Canvas size'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('Canvas-Canvas size-controls')),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('QR creates in one undo and can be edited in Objects', (tester) async {
    await openEditor(tester,const Size(340,730));
    await tester.tap(find.byTooltip('Add object'));
    await tester.pumpAndSettle();
    final qr=find.descendant(of:find.byType(BottomSheet),matching:find.text('QR code'));
    await tester.ensureVisible(qr);
    await tester.tap(qr);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a URL or text'),findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField,'URL or text'),'https://example.com');
    await tester.tap(find.text('Generate'));
    await tester.pumpAndSettle();
    final edit=find.text('Edit QR content');
    expect(edit,findsOneWidget);
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(find.text('https://example.com'),findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('Objects-QR properties')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('canvas is locked by default; fast layer drag does not pan the artboard', (tester) async {
    final p=Project()..width=400..height=400;
    p.layers=[
      Layer('tiny','shape','Tiny circle',125,125)..shape='Circle'..w=20..h=20,
      Layer('caption','text','Caption',265,125)..text='TEXT'..size=28..w=100,
      Layer('locked','shape','Locked circle',300,300)..shape='Circle'..w=50..h=50..locked=true,
    ];
    File('${temp.path}/typolab.json').writeAsStringSync(p.encode());
    await openEditor(tester,const Size(360,810));
    final art=find.byWidgetPredicate((widget)=>widget is CustomPaint&&widget.painter is ArtPainter);
    ArtPainter paint()=>tester.widget<CustomPaint>(art).painter! as ArtPainter;
    Offset point(double x,double y)=>tester.getTopLeft(art)+Offset(x,y)*paint().zoom;
    Layer layer(String id)=>paint().renderer.project.layers.firstWhere((l)=>l.id==id);
    final original=tester.getRect(art);
    // Empty space and locked layers cannot accidentally move the canvas.
    await tester.dragFrom(point(75,300),const Offset(30,-25));
    await tester.pumpAndSettle();
    expect(tester.getRect(art),original);
    await tester.dragFrom(point(300,300),const Offset(-35,-35));
    await tester.pumpAndSettle();
    expect(tester.getRect(art),original);
    expect(layer('locked').x,300);
    // First movement crosses touch slop and leaves the small object.
    final gesture=await tester.startGesture(point(125,125));
    await gesture.moveBy(const Offset(36,20));
    await tester.pump();
    await gesture.moveBy(const Offset(14,10));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(layer('tiny').x,greaterThan(125));
    expect(tester.getRect(art),original);
    expect(tester.widget<IconButton>(find.byKey(const ValueKey('editor-undo'))).onPressed,isNotNull);
    await tester.tap(find.byKey(const ValueKey('editor-undo')));
    await tester.pumpAndSettle();
    expect(layer('tiny').x,125);
    // An ordinary text drag also changes the layer, not the canvas.
    await tester.dragFrom(point(265,125),const Offset(25,40));
    await tester.pumpAndSettle();
    expect(layer('caption').y,greaterThan(125));
    expect(tester.getRect(art),original);
    final dock=find.byKey(const ValueKey('workspace-zoom'));
    // Explicitly entering Pan workspace is the only drag that navigates.
    await tester.tap(dock);await tester.pumpAndSettle();
    await tester.tap(find.text('Pan workspace'));await tester.pumpAndSettle();
    final captionX=layer('caption').x;
    final pan=await tester.startGesture(point(75,300));
    await pan.moveBy(const Offset(22,-18));await tester.pump();
    await pan.moveBy(const Offset(25,-15));await tester.pump();
    await pan.up();await tester.pumpAndSettle();
    final panned=tester.getRect(art);
    expect(panned, isNot(original));
    expect(layer('caption').x,captionX);
    await tester.tap(dock);await tester.pumpAndSettle();
    await tester.tap(find.text('Pan workspace'));await tester.pumpAndSettle();
    await tester.dragFrom(tester.getCenter(find.byKey(const ValueKey('canvas-gestures'))),const Offset(-20,-20));
    await tester.pumpAndSettle();
    expect(tester.getRect(art),panned);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('compact corner canvas menu leaves the whole viewport available', (tester) async {
    await openEditor(tester,const Size(320,640),scale:1.35);
    final dock=find.byKey(const ValueKey('workspace-zoom'));
    final info=find.byKey(const ValueKey('workspace-view-info'));
    final art=tester.getRect(find.byKey(const ValueKey('artboard')));
    final gestures=tester.getRect(find.byKey(const ValueKey('canvas-gestures')));
    final button=tester.getRect(dock);
    expect(gestures,art);
    expect(button.size,const Size(48,48));
    expect(art.right-button.right,4);
    expect(art.bottom-button.bottom,4);
    expect(info,findsNothing);
    await tester.tap(dock);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(info).data,startsWith('1080 × 1350 · '));
    for(final label in ['Exact zoom','Fit canvas','Zoom in','Zoom out','Pan workspace','Grid overlay','Focus mode']){
      expect(find.text(label),findsOneWidget);
    }
    expect(find.byWidgetPredicate((widget)=>widget is PopupMenuItem<String> && widget.enabled),findsNWidgets(7));
    await tester.tap(find.text('Grid overlay'));
    await tester.pumpAndSettle();
    expect(info,findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Settings changes the live theme and persists appearance at 280 dp', (tester) async {
    await openEditor(tester,const Size(280,620),scale:1.6);
    final settings=find.byKey(const ValueKey('open-settings'));
    final list=find.byKey(const ValueKey('studio-settings-list'));
    expect(settings,findsNothing);
    final setup=find.byKey(const ValueKey('nav-Setup'));
    await tester.ensureVisible(setup);
    await tester.tap(setup);
    await tester.pumpAndSettle();
    await tester.ensureVisible(settings);
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(list,findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Light'));
      await Future<void>.delayed(const Duration(milliseconds:60));
    });
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(list)).brightness,Brightness.light);
    final beforeAccent=Theme.of(tester.element(list)).colorScheme.primary;
    final sky=find.byTooltip('Sky accent');
    await tester.ensureVisible(sky);
    await tester.runAsync(() async {
      await tester.tap(sky);
      await Future<void>.delayed(const Duration(milliseconds:60));
    });
    await tester.pumpAndSettle();
    final changedAccent=Theme.of(tester.element(list)).colorScheme.primary;
    expect(changedAccent,isNot(beforeAccent));
    await tester.pageBack();
    await tester.pumpAndSettle();
    final art=find.byKey(const ValueKey('artboard'));
    expect(Theme.of(tester.element(art)).colorScheme.primary,changedAccent);
    await tester.runAsync(() async {
      final f=File('${temp.path}/workspace_preferences.json');
      for(var i=0;i<25;i++){
        if(await f.exists()&&(await f.readAsString()).contains(0xff5abaf8.toString()))break;
        await Future<void>.delayed(const Duration(milliseconds:20));
      }
      final saved=await f.readAsString();
      expect(saved,contains('"theme":"light"'));
      expect(saved,contains(0xff5abaf8.toString()));
    });
    await tester.pumpWidget(const SizedBox());
    await openEditor(tester,const Size(280,620),scale:1.6);
    expect(Theme.of(tester.element(art)).brightness,Brightness.light);
    expect(Theme.of(tester.element(art)).colorScheme.primary,changedAccent);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('custom canvas dimensions remain reachable above the landscape keyboard', (tester) async {
    await openEditor(tester,const Size(680,360),scale:1.5);
    final canvas=find.byKey(const ValueKey('nav-Canvas'));
    await tester.ensureVisible(canvas);
    await tester.tap(canvas);
    await tester.pumpAndSettle();
    final custom=find.textContaining(' · Custom').first;
    await tester.ensureVisible(custom);
    await tester.tap(custom);
    await tester.pumpAndSettle();
    tester.view.viewInsets=const FakeViewPadding(bottom:150);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final height=find.widgetWithText(TextField,'Height (px)');
    await tester.ensureVisible(height);
    expect(height.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    tester.view.resetViewInsets();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('compact Exact Zoom rejects invalid input and applies a 1% increment', (tester) async {
    await openEditor(tester, const Size(280,620), scale:1.6);
    final dock = find.byKey(const ValueKey('workspace-zoom'));
    await tester.tap(dock);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exact zoom'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('exact-zoom-percent'));
    final apply = find.widgetWithText(FilledButton, 'Apply');
    final bounds=tester.getSize(find.byKey(const ValueKey('exact-zoom-popup')));
    expect(bounds.width,lessThan(280));
    expect(bounds.height,lessThan(235));
    await tester.enterText(field,'1001');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(apply).onPressed,isNull);
    await tester.enterText(field,'99');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Increase zoom by 1%'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller?.text,'100');
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.textContaining(' · 100%'),findsNothing);
    await tester.tap(dock);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const ValueKey('workspace-view-info'))).data,endsWith(' · 100%'));
    await tester.tap(find.text('Fit canvas'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('workspace-view-info')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('narrow layout keeps canvas and list choices reachable', (tester) async {
    await openEditor(tester, const Size(320,640), scale: 1.35);
    final artboard = find.byKey(const ValueKey('artboard'));
    final normalHeight = tester.getSize(artboard).height;
    await tester.tap(find.byTooltip('Hide inspector'));
    await tester.pumpAndSettle();
    expect(tester.getSize(artboard).height, greaterThan(normalHeight));
    await tester.ensureVisible(find.byKey(const ValueKey('nav-Layers')));
    await tester.tap(find.byKey(const ValueKey('nav-Layers')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('nav-Text')));
    await tester.tap(find.byKey(const ValueKey('nav-Text')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Font family'));
    await tester.tap(find.text('Font family'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('font-library-search')),'monospace');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('font-family-monospace')));
    await tester.pumpAndSettle();
    expect(find.text('monospace'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('landscape canvas does not change size while browsing tools or inserting a vector sticker', (tester) async {
    await openEditor(tester, const Size(740,375), scale: 1.2);
    final artboard = find.byKey(const ValueKey('artboard'));
    final initial = tester.getSize(artboard);
    await tester.ensureVisible(find.byKey(const ValueKey('nav-Add')));
    await tester.tap(find.byTooltip('Add object'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sticker'));
    await tester.pumpAndSettle();
    expect(find.text('Sticker').hitTestable(),findsOneWidget);
    await tester.tap(find.text('Sticker'));
    await tester.pumpAndSettle();
    final label = studioStickers.first.label;
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(tester.getSize(artboard), initial);
    expect(find.text(label), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('all inspector tabs open at 320 dp and 160 percent text', (tester) async {
    await openEditor(tester, const Size(320,600), scale: 1.6);
    const names=['Text','Objects','Move','Style','FX','Canvas','Finish','Projects','Setup','Layers'];
    Future<void> settleSheet() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds:400));
    }
    for(final name in names){
      final tab=find.byKey(ValueKey('nav-$name'));
      await tester.ensureVisible(tab);
      await tester.pump(const Duration(milliseconds:250));
      await tester.tap(tab);
      await settleSheet();
      expect(tester.takeException(),isNull,reason:'inspector $name');
    }
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('repeated text dialog apply and cancel survives route teardown', (tester) async {
    await openEditor(tester,const Size(390,760));
    await tester.ensureVisible(find.byKey(const ValueKey('nav-Text')));
    await tester.tap(find.byKey(const ValueKey('nav-Text')));
    await tester.pumpAndSettle();
    for(var i=0;i<3;i++){
      await tester.ensureVisible(find.text('Edit text'));
      await tester.tap(find.text('Edit text'));
      await tester.pumpAndSettle();
      final field=find.descendant(of:find.byType(AlertDialog),matching:find.byType(TextField));
      await tester.enterText(field,'Test title $i');
      await tester.tap(find.text(i.isEven?'Apply':'Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull,reason:'text dialog iteration $i');
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('add menu closes before QR editor opens and cancels', (tester) async {
    await openEditor(tester,const Size(390,760));
    for(var i=0;i<3;i++){
      await tester.ensureVisible(find.byKey(const ValueKey('nav-Add')));
    await tester.tap(find.byTooltip('Add object'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('QR code'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('QR code'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog),findsOneWidget);
      await tester.enterText(find.descendant(of:find.byType(AlertDialog),matching:find.byType(TextField)),'https://example.com');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull,reason:'QR iteration $i');
    }
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('property toolbar clips and scrolls without squeezing options', (tester) async {
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Align(alignment:Alignment.topLeft,child:SizedBox(width:220,child:PropertyStrip(children:[
      for(var i=0;i<10;i++)SizedBox(width:112,height:48,child:TextButton(onPressed:(){},child:Text('Option $i')))
    ]))))));
    final first=find.text('Option 0'),last=find.text('Option 9');
    expect(first.hitTestable(),findsOneWidget);
    expect(last.hitTestable(),findsNothing);
    final scroll=find.descendant(of:find.byType(PropertyStrip),matching:find.byType(SingleChildScrollView));
    expect(scroll,findsOneWidget);
    final state=tester.state<ScrollableState>(find.descendant(of:scroll,matching:find.byType(Scrollable)));
    expect(state.position.maxScrollExtent,greaterThan(0));
    state.position.jumpTo(state.position.maxScrollExtent);
    await tester.pump();
    expect(last.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('compact inspector remains reachable at 280 dp', (tester) async {
    await openEditor(tester,const Size(280,560),scale:1.4);
    final tabs=find.byKey(const ValueKey('bottom-tool-navigation'));
    expect(tabs,findsOneWidget);
    expect(find.byKey(const ValueKey('inspector-quick-tabs')),findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('nav-Text')));
    await tester.tap(find.byKey(const ValueKey('nav-Text')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit text'));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('command palette filters and opens existing tools', (tester) async {
    await openEditor(tester,const Size(320,640));
    await tester.tap(find.byTooltip('Command search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('command-query')),'repeat grid');
    await tester.pumpAndSettle();
    expect(find.descendant(of:find.byType(BottomSheet),matching:find.text('Repeat grid')),findsOneWidget);
    await tester.tap(find.descendant(of:find.byType(BottomSheet),matching:find.text('Repeat grid')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog),findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('live property slider commits without rebuilding its parent', (tester) async {
    double live=20;int starts=0,ends=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:LivePropertySlider(label:'Test',value:20,min:0,max:100,onStart:()=>starts++,onLive:(v)=>live=v,onEnd:()=>ends++,onExact:(){}))));
    await tester.drag(find.byType(Slider),const Offset(120,0));
    await tester.pumpAndSettle();
    expect(starts,1);expect(ends,1);expect(live,isNot(20));expect(tester.takeException(),isNull);
  });
  testWidgets('Motif studio opens from Move and inserts editable copies at compact width', (tester) async {
    await openEditor(tester,const Size(320,660),scale:1.25);
    final tab=find.byKey(const ValueKey('nav-Move'));
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Motif studio'));
    await tester.tap(find.text('Motif studio'));
    await tester.pumpAndSettle();
    final launch=find.text('Create editable motif');
    await tester.ensureVisible(launch);
    await tester.tap(launch);
    await tester.pumpAndSettle();
    expect(find.text('Make 12 copies'),findsOneWidget);
    await tester.tap(find.text('Make 12 copies'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Layer actions'),findsNWidgets(14));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Batch text route applies a prefix with no overflow or dialog lifecycle error', (tester) async {
    await openEditor(tester,const Size(320,660),scale:1.25);
    final tab=find.byKey(const ValueKey('nav-Text'));
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Batch text tools'));
    await tester.tap(find.text('Batch text tools'));
    await tester.pumpAndSettle();
    final launch=find.text('Open batch text');
    await tester.ensureVisible(launch);
    await tester.tap(launch);
    await tester.pumpAndSettle();
    final prefix=find.widgetWithText(TextField,'Prefix');
    await tester.ensureVisible(prefix);
    await tester.enterText(prefix,'NEW ');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply to text layers'));
    await tester.pumpAndSettle();
    expect(find.text('Updated 1 text layers · Undo available'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('top history stays reachable at 280 dp after the bottom strip scrolls', (tester) async {
    await openEditor(tester,const Size(280,620),scale:1.5);
    final undo=find.byKey(const ValueKey('editor-undo'));
    final redo=find.byKey(const ValueKey('editor-redo'));
    final art=find.byKey(const ValueKey('artboard'));
    expect(tester.getRect(undo).bottom,lessThanOrEqualTo(tester.getRect(art).top));
    expect(tester.getRect(undo).right,lessThanOrEqualTo(tester.getRect(redo).left));
    expect(find.byKey(const ValueKey('nav-Undo')),findsNothing);
    expect(find.byKey(const ValueKey('nav-Redo')),findsNothing);

    final projects=find.byKey(const ValueKey('nav-Projects'));
    await tester.ensureVisible(projects);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nav-Quick')).hitTestable(),findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('nav-Add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add object'));
    await tester.pumpAndSettle();
    final added=find.descendant(of:find.byType(BottomSheet),matching:find.text('Text'));
    await tester.ensureVisible(added);
    await tester.tap(added);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(undo).onPressed,isNotNull);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(redo).onPressed,isNotNull);
    await tester.tap(redo);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(undo).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('hidden layer has only one eye and can be shown again', (tester) async {
    await openEditor(tester,const Size(280,650),scale:1.5);
    final hide=find.byTooltip('Hide layer').first;
    await tester.ensureVisible(hide);
    await tester.tap(hide);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hidden'),findsNothing);
    expect(find.byIcon(Icons.visibility_off_outlined),findsOneWidget);
    final show=find.byTooltip('Show layer');
    expect(show,findsOneWidget);
    await tester.tap(show);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.visibility_off_outlined),findsNothing);
    expect(find.byTooltip('Hide layer'),findsNWidgets(2));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('neighboring Text property tiles have distinct icons and readable titles', (tester) async {
    await openEditor(tester,const Size(280,620),scale:1.6);
    final text=find.byKey(const ValueKey('nav-Text'));
    await tester.ensureVisible(text);
    await tester.tap(text);
    await tester.pumpAndSettle();
    final sectionIcons=<IconData?>{};
    for(final label in ['Typography','Text ornaments','Text frames','Text warp','Preset gallery','Quick lettering']){
      final tile=find.byKey(ValueKey('Text-$label'));
      expect(find.descendant(of:tile,matching:find.text(label)),findsOneWidget);
      final icon=tester.widget<Icon>(find.descendant(of:tile,matching:find.byType(Icon)));
      expect(sectionIcons.add(icon.icon),isTrue);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('one undivided toolbar scrolls and layer menu locks only its row', (tester) async {
    await openEditor(tester,const Size(280,650),scale:1.5);
    final toolbar=find.byKey(const ValueKey('bottom-tool-navigation'));
    final strip=find.byKey(const ValueKey('studio-toolbar-scroll'));
    expect(find.descendant(of:toolbar,matching:find.byType(VerticalDivider)),findsNothing);
    expect(find.descendant(of:toolbar,matching:find.byType(Divider)),findsNothing);
    expect(find.byKey(const ValueKey('nav-Add')).hitTestable(),findsOneWidget);
    await tester.drag(strip,const Offset(-270,0));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nav-Add')).hitTestable(),findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('nav-Add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add object'));
    await tester.pumpAndSettle();
    final add=find.descendant(of:find.byType(BottomSheet),matching:find.text('Text'));
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    final layers=find.byKey(const ValueKey('nav-Layers'));
    // Adding text opens its inspector.
    await tester.ensureVisible(layers);
    await tester.tap(layers);
    await tester.pumpAndSettle();
    final menu=find.byTooltip('Layer actions').first;
    expect(find.byKey(const ValueKey('layer-selection')),findsOneWidget);
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lock layer'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Locked'),findsOneWidget);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    final deletion=find.ancestor(of:find.text('Delete layer'),matching:find.byType(PopupMenuItem<VoidCallback>));
    expect(tester.widget<PopupMenuItem<VoidCallback>>(deletion).enabled,isFalse);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('bottom bar labels every tool and Guides is in Canvas only', (tester) async {
    await openEditor(tester,const Size(320,660),scale:1.25);
    for(final label in ['Add','Quick','Layers','Text','Move','Objects','Style','FX','Canvas','Finish','Projects','Setup','Actions']){
      expect(find.descendant(of:find.byKey(ValueKey('nav-$label')),matching:find.text(label)),findsOneWidget);
    }
    expect(find.byKey(const ValueKey('nav-Presets')),findsNothing);
    expect(find.byKey(const ValueKey('nav-Guides')),findsNothing);
    final canvas=find.byKey(const ValueKey('nav-Canvas'));
    await tester.ensureVisible(canvas);
    await tester.tap(canvas);
    await tester.pumpAndSettle();
    final option=find.byKey(const ValueKey('Canvas-Composition guides'));
    await tester.ensureVisible(option);
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('Canvas-Composition guides-controls')),findsOneWidget);
    await tester.tap(find.byTooltip('Collapse property section'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('Canvas-Composition guides-controls')),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('4× Export writes the default canvas to a full-size PNG', (tester) async {
    await openEditor(tester,const Size(380,780));
    const exportChannel=MethodChannel('typolab/export');
    final saved=Completer<ByteData>();
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(exportChannel,(call) async {
      if(call.method!='saveToDevice')return null;
      final path=call.arguments['path'] as String;
      try {
        saved.complete(ByteData.sublistView(await File(path).readAsBytes()));
      } catch(error,stack) {
        saved.completeError(error,stack);
      }
      return 'Pictures/TypoLab/design.png';
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(exportChannel,null));
    await tester.tap(find.byTooltip('Export'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4×'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-export')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:450));
    // Pump the widget clock while native raster and file futures finish in
    // real time. The indeterminate progress indicator cannot settle first.
    final watch=Stopwatch()..start();
    while((!saved.isCompleted||find.text('Rendering artwork…').evaluate().isNotEmpty)
          &&watch.elapsed<const Duration(seconds:30)){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:20)));
      await tester.pump(const Duration(milliseconds:16));
    }
    expect(saved.isCompleted,isTrue,reason:'Save-to-device channel should receive the PNG');
    final output=await saved.future;
    expect(output.getUint32(16),4320);
    expect(output.getUint32(20),5400);
    expect(find.text('Rendering artwork…'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Export carries custom size and transparency into Batch export', (tester) async {
    await openEditor(tester,const Size(380,780));
    await tester.tap(find.byTooltip('Export'));
    await tester.pumpAndSettle();
    final custom=find.widgetWithText(SwitchListTile,'Custom output dimensions');
    await tester.ensureVisible(custom);
    await tester.tap(custom);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField,'Width'),'321');
    await tester.enterText(find.widgetWithText(TextFormField,'Height'),'237');
    await tester.pumpAndSettle();
    final transparent=find.widgetWithText(SwitchListTile,'Transparent background');
    await tester.ensureVisible(transparent);
    if(!tester.widget<SwitchListTile>(transparent).value)await tester.tap(transparent);
    await tester.pumpAndSettle();
    final format=find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(format);
    await tester.tap(format);
    await tester.pumpAndSettle();
    await tester.tap(find.text('JPG').last);
    await tester.pumpAndSettle();
    final slider=find.byType(Slider);
    await tester.ensureVisible(slider);
    await tester.tap(slider);
    await tester.pumpAndSettle();
    final quality=tester.widget<Text>(find.textContaining('Quality · ')).data!.split(' · ').last;
    expect(quality,isNot('95%'));
    final batch=find.byTooltip('Batch export');
    await tester.ensureVisible(batch);
    await tester.tap(batch);
    await tester.pumpAndSettle();
    expect(find.text('321 × 237 px'),findsOneWidget);
    expect(find.text('Quality · $quality'),findsOneWidget);
    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile,'Keep transparency in PNG/WebP')).value,isTrue);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Text preset gallery applies an editable style in one undo step', (tester) async {
    await openEditor(tester,const Size(320,650),scale:1.2);
    final text=find.byKey(const ValueKey('nav-Text'));
    await tester.ensureVisible(text);
    await tester.tap(text);
    await tester.pumpAndSettle();
    final presets=find.byKey(const ValueKey('Text-Preset gallery'));
    await tester.ensureVisible(presets);
    await tester.tap(presets);
    await tester.pumpAndSettle();
    final browse=find.text('Browse editable text presets');
    await tester.ensureVisible(browse);
    await tester.tap(browse);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('preset-search')),'Bare Caption');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('preset-Bare Caption')));
    await tester.pumpAndSettle();
    expect(find.text('Bare Caption applied · Text stays editable'),findsOneWidget);
    final undo=find.byKey(const ValueKey('editor-undo')),redo=find.byKey(const ValueKey('editor-redo'));
    expect(tester.widget<IconButton>(undo).onPressed,isNotNull);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(undo).onPressed,isNull);
    expect(tester.widget<IconButton>(redo).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
  });

}
