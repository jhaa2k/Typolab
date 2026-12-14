import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:typolab/model.dart';
import 'package:typolab/renderer.dart';

void main() {
  test('hollow shapes and photo frame corners pass taps to the visible layer underneath', () {
    final base = Layer('base', 'shape', 'Base', 100, 100)
      ..w = 200
      ..h = 200;
    final top = Layer('top', 'shape', 'Ring', 100, 100)
      ..shape = 'Ring'
      ..w = 100
      ..h = 100;
    final project = Project()..layers = [base, top];
    final renderer = StudioRenderer(project, {});
    expect(renderer.hit(const Offset(100, 100)), same(base));
    expect(renderer.hit(const Offset(145, 100)), same(top));
    top.rotation = 45;
    expect(renderer.hit(const Offset(100, 100)), same(base));
    top.opacity = 0;
    expect(renderer.hit(const Offset(145, 100)), same(base));
    final photo = Layer('image', 'image', 'Circular photo', 100, 100)
      ..shape = 'Circle'
      ..w = 100
      ..h = 100;
    project.layers.add(photo);
    expect(renderer.hit(const Offset(53, 53)), same(base));
    expect(renderer.hit(const Offset(100, 100)), same(photo));
    photo.locked = true;
    expect(renderer.hit(const Offset(100, 100)), same(base));
  });
}
