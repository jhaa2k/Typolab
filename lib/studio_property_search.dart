/// Search phrases describe what controls actually do, not just the panel title.
const _propertyTerms = <String, String>{
  'Typography': 'font family size weight wrap box tracking kerning spacing line height curve italic underline strike',
  'Text frames': 'columns paragraph direction rtl ltr',
  'Inline typography': 'rich text format runs bold italic',
  '3D typography': 'extrusion depth tilt light direction',
  'Fill & gradient': 'color stops radial mesh solid corner radius stroke outline border gradient primary secondary',
  'Position & alignment': 'coordinates center canvas nudge left right top bottom',
  'Selection alignment': 'align selected multiple layers',
  'Safe area alignment': 'align canvas inset margins',
  'Transform': 'width height size ratio lock rotate flip mirror scale dimensions',
  'Precise spacing': 'gaps distribute layers',
  'Non-destructive crop': 'frame fit contain crop zoom pan circle rounded pill',
  'Erase & restore': 'mask brush eraser recover feather invert selection lasso',
  'QR properties': 'barcode qr url link payload error recovery quiet zone qr ink',
  'Canvas size': 'width height resolution dimension resize portrait landscape presets',
  'Grid & safe zones': 'rows columns snapping guides safe area margin',
  'Composition guides': 'golden ratio thirds diagonals margins safe rectangle baseline',
  'Compositing': 'opacity blend gaussian clipping frosted glass',
  'Tone studio': 'color correction detail curves retouch',
  'Image processing': 'restore original photo remove background',
  'Photo Lab': 'crop color key alpha negative solarize',
  'App settings': 'appearance theme accent software preferences',
  'Performance': 'preview quality speed fast render',
};

bool matchesStudioProperty(String name, String query) {
  final index = '$name ${_propertyTerms[name] ?? ''}'.toLowerCase();
  return query.toLowerCase().trim().split(RegExp(r'\s+')).every(index.contains);
}
