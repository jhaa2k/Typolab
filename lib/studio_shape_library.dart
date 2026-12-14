import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart';

class StudioShape {
  const StudioShape(this.id, this.category, [this.path, this.aspect = 1]);
  final String id, category;
  final String? path;
  final double aspect;
}

// Closed editable silhouettes in normalized 100-unit art space. Built-in
// geometry is still drawn by the original renderer, including its properties.
const studioShapes = <StudioShape>[
  StudioShape('Rectangle', 'Basics'),
  StudioShape('Circle', 'Basics'),
  StudioShape('Triangle', 'Basics'),
  StudioShape('Polygon', 'Basics'),
  StudioShape('Hexagon', 'Basics'),
  StudioShape('Diamond', 'Basics'),
  StudioShape('Line', 'Basics'),
  StudioShape('Pill', 'Basics'),
  StudioShape('Trapezoid', 'Basics'),
  StudioShape('Pentagon', 'Basics', 'M50 3 98 39 80 96 20 96 2 39Z'),
  StudioShape('Octagon', 'Basics', 'M29 4H71L96 29V71L71 96H29L4 71V29Z'),
  StudioShape('Slant', 'Basics', 'M23 12H97L77 88H3Z', 1.2),
  StudioShape('Right triangle', 'Basics', 'M5 5V95H95Z'),
  StudioShape(
    'Squircle',
    'Basics',
    'M50 4C85 4 96 15 96 50S85 96 50 96 4 85 4 50 15 4 50 4Z',
  ),
  StudioShape('Arch', 'Basics', 'M7 96V48a43 43 0 1 1 86 0v48Z'),
  StudioShape('Semicircle', 'Basics', 'M4 96a46 89 0 1 1 92 0Z', 2),
  StudioShape('Quadrant', 'Basics', 'M5 5a90 90 0 0 1 90 90H5Z'),
  StudioShape('Arrow', 'Arrows'),
  StudioShape('Chevron', 'Arrows'),
  StudioShape('Left arrow', 'Arrows', 'M4 50 41 6V31H96V69H41V94Z', 1.36),
  StudioShape('Up arrow', 'Arrows', 'M50 4 94 41H69V96H31V41H6Z'),
  StudioShape('Down arrow', 'Arrows', 'M50 96 6 59H31V4H69V59H94Z'),
  StudioShape(
    'Double arrow',
    'Arrows',
    'M2 50 30 12V32H70V12L98 50 70 88V68H30V88Z',
    1.4,
  ),
  StudioShape(
    'Curved arrow',
    'Arrows',
    'M5 74Q17 20 60 25V5L96 34 60 63V45Q26 42 5 92Z',
  ),
  StudioShape(
    'Turn arrow',
    'Arrows',
    'M9 90V55Q9 22 43 22H63V6L95 34 63 62V46H44Q32 46 32 57V90Z',
  ),
  StudioShape(
    'Pointer',
    'Arrows',
    'M13 4 91 54 55 57 73 87 55 98 38 67 16 91Z',
  ),
  StudioShape('Heart', 'Badges'),
  StudioShape('Shield', 'Badges'),
  StudioShape('Bubble', 'Badges'),
  StudioShape('Burst', 'Badges'),
  StudioShape('Ribbon flag', 'Badges', 'M19 4H81V97L50 78 19 97Z', .72),
  StudioShape(
    'Ticket',
    'Badges',
    'M5 9H95V34a16 16 0 0 0 0 32V91H5V66a16 16 0 0 0 0 -32Z',
    1.45,
  ),
  StudioShape('Notched label', 'Badges', 'M4 5H96L78 50 96 95H4L22 50Z', 1.45),
  StudioShape(
    'Tag',
    'Badges',
    'M5 29 28 7H92V71L70 94Z M64 24a8 8 0 1 0 16 0a8 8 0 1 0 -16 0Z',
  ),
  StudioShape(
    'Chat cloud',
    'Badges',
    'M17 18Q22 5 40 9Q63 0 78 15Q97 17 96 42Q96 67 74 73H43L24 94 28 73Q4 71 4 45Q4 23 17 18Z',
    1.1,
  ),
  StudioShape('Crown', 'Badges', 'M4 24 28 46 50 9 72 46 96 24 84 89H16Z'),
  StudioShape('Star', 'Accents'),
  StudioShape(
    'Sparkle',
    'Accents',
    'M50 2Q58 42 98 50Q58 58 50 98Q42 58 2 50Q42 42 50 2Z',
  ),
  StudioShape('Blob', 'Accents'),
  StudioShape('Ring', 'Accents'),
  StudioShape('Cross', 'Accents'),
  StudioShape('Crescent', 'Accents'),
  StudioShape('Lightning', 'Accents', 'M53 3H83L64 37H88L26 97 43 55H16Z', .67),
  StudioShape(
    'Droplet',
    'Accents',
    'M50 5C32 35 12 50 12 68a38 28 0 1 0 76 0C88 50 68 35 50 5Z',
    .75,
  ),
  StudioShape('Leaf', 'Accents', 'M9 88Q12 13 94 5Q90 83 30 86L12 98Z'),
  StudioShape(
    'Petal',
    'Accents',
    'M50 3Q90 23 87 57Q83 86 50 96Q17 86 13 57Q10 23 50 3Z',
  ),
  StudioShape(
    'Scallop',
    'Accents',
    'M50 17Q63 0 78 15Q89 22 84 36Q103 45 93 63Q87 75 73 76Q70 99 50 94Q33 99 27 76Q12 75 7 63Q-3 45 16 36Q11 22 22 15Q37 0 50 17Z',
  ),
  StudioShape(
    'Wave ribbon',
    'Accents',
    'M3 31Q25 5 50 31T97 31V67Q75 93 50 67T3 67Z',
    1.75,
  ),
  StudioShape(
    'Rounded frame',
    'Frames',
    'M4 25Q4 4 25 4H75Q96 4 96 25V75Q96 96 75 96H25Q4 96 4 75Z M18 25Q18 18 25 18H75Q82 18 82 25V75Q82 82 75 82H25Q18 82 18 75Z',
  ),
  StudioShape(
    'Film frame',
    'Frames',
    'M5 5H95V95H5Z M19 24H81V76H19Z M12 9H25V18H12Z M44 9H56V18H44Z M75 9H88V18H75Z M12 82H25V91H12Z M44 82H56V91H44Z M75 82H88V91H75Z',
    1.25,
  ),
  StudioShape(
    'Diamond frame',
    'Frames',
    'M50 2 98 50 50 98 2 50Z M50 23 77 50 50 77 23 50Z',
  ),
  StudioShape(
    'Arch frame',
    'Frames',
    'M7 96V48a43 43 0 1 1 86 0v48Z M21 82V48a29 29 0 1 1 58 0v34Z',
  ),
  StudioShape(
    'Hex frame',
    'Frames',
    'M25 5H75L98 50 75 95H25L2 50Z M34 19H66L82 50 66 81H34L18 50Z',
  ),
  StudioShape('Barrel', 'Basics', 'M19 8H81Q99 50 81 92H19Q1 50 19 8Z'),
  StudioShape('Lens', 'Basics', 'M3 50Q50 -24 97 50Q50 124 3 50Z', 1.5),
  StudioShape(
      'Capsule cut', 'Basics', 'M6 35 28 13H72L94 35V65L72 87H28L6 65Z', 1.45),
  StudioShape('Parametric kite', 'Basics', 'M50 3 95 40 50 97 5 40Z', .8),
  StudioShape('Inverted trapezoid', 'Basics', 'M4 9H96L78 91H22Z'),
  StudioShape('Tall slant', 'Basics', 'M15 17 83 3V83L15 97Z', .7),
  StudioShape('Semicircle cut', 'Basics', 'M4 5H96V95H4V69a19 19 0 0 0 0 -38Z'),
  StudioShape('Chamfered box', 'Basics',
      'M9 4H76L96 24V91Q96 96 91 96H9Q4 96 4 91V9Q4 4 9 4Z'),
  StudioShape('Rounded wedge', 'Basics',
      'M8 14Q8 4 20 7L91 40Q105 50 91 60L20 93Q8 96 8 86Z'),
  StudioShape('Corner slice', 'Basics', 'M4 4H96V45H45V96H4Z'),
  StudioShape(
      'Map pin',
      'Symbols',
      'M50 96C41 84 13 54 13 40a37 37 0 0 1 74 0C87 54 59 84 50 96Z M50 25a13 13 0 1 0 0 26a13 13 0 1 0 0 -26Z',
      .8),
  StudioShape('Keyhole', 'Symbols', 'M36 52a25 25 0 1 1 28 0l13 43H23Z', .75),
  StudioShape(
      'Lock',
      'Symbols',
      'M18 41H25V28a25 25 0 1 1 50 0v13H82Q92 41 92 51V86Q92 96 82 96H18Q8 96 8 86V51Q8 41 18 41Z M35 41H65V28a15 15 0 1 0 -30 0Z',
      .9),
  StudioShape('Bookmark', 'Symbols',
      'M18 5H80Q88 5 88 13V94L50 73 12 94V13Q12 5 18 5Z', .68),
  StudioShape(
      'Open book',
      'Symbols',
      'M3 13Q27 4 50 21Q73 4 97 13V83Q72 79 50 94Q28 79 3 83Z M46 23V85L54 85V23Z',
      1.27),
  StudioShape('Music note', 'Symbols',
      'M46 13 92 4V70Q91 86 73 88Q58 89 58 77Q58 62 77 59V28L58 32V79Q57 94 37 97Q20 98 19 85Q18 69 46 66Z'),
  StudioShape(
      'Play', 'Symbols', 'M22 8Q16 5 16 15V85Q16 95 23 91L88 54Q95 50 88 46Z'),
  StudioShape('Pause', 'Symbols', 'M15 10H39V90H15Z M61 10H85V90H61Z'),
  StudioShape('Calendar', 'Symbols',
      'M8 16H23V5H34V16H66V5H77V16H92V96H8Z M20 43V83H80V43Z'),
  StudioShape(
      'Camera',
      'Symbols',
      'M6 27H28L36 13H64L72 27H94V88H6Z M50 39a19 19 0 1 0 0 38a19 19 0 1 0 0 -38Z',
      1.3),
  StudioShape(
      'Image',
      'Symbols',
      'M4 8H96V92H4Z M14 79 37 49 52 66 68 42 86 63V18H14Z M30 26a7 7 0 1 0 0 14a7 7 0 1 0 0 -14Z',
      1.22),
  StudioShape('Envelope', 'Symbols',
      'M5 17H95V83H5Z M10 27 50 57 90 27 84 20 50 46 16 20Z', 1.36),
  StudioShape('Shopping bag', 'Symbols',
      'M15 32H29V26a21 21 0 1 1 42 0v6H85L94 95H6Z M38 32H62V26a12 12 0 1 0 -24 0Z'),
  StudioShape('Gift', 'Symbols',
      'M7 35H41Q9 33 17 15Q25 -3 50 23Q72 -3 82 15Q90 33 59 35H93V57H86V94H14V57H7Z M45 35V94H55V35Z'),
  StudioShape('Mountain', 'Symbols', 'M3 89 39 24 56 53 69 35 97 89Z', 1.3),
  StudioShape('Pine', 'Symbols',
      'M50 4 76 39H65L88 66H74L96 86H57V96H43V86H4L26 66H12L35 39H24Z'),
  StudioShape('Sun rays', 'Symbols',
      'M43 4H57V23H43Z M77 13 87 23 73 36 64 26Z M77 43H96V57H77Z M76 64 89 79 79 89 65 75Z M43 77H57V96H43Z M25 64 35 75 20 89 10 79Z M4 43H23V57H4Z M13 23 23 13 36 26 26 36Z M50 28a22 22 0 1 0 0 44a22 22 0 1 0 0 -44Z'),
  StudioShape(
      'Cloud',
      'Symbols',
      'M23 81Q3 81 3 60Q3 42 22 40Q25 18 48 18Q73 18 78 41Q97 41 97 61Q97 81 77 81Z',
      1.35),
  StudioShape('Umbrella', 'Symbols',
      'M4 51a46 46 0 0 1 92 0Q82 40 69 51Q62 44 55 47V82Q55 96 43 96Q31 96 29 83H38Q39 87 43 87Q46 87 46 82V46Q39 46 31 51Q17 40 4 51Z'),
  StudioShape(
      'Hourglass',
      'Symbols',
      'M14 4H86V14H78Q76 36 56 50Q76 64 78 86H86V96H14V86H22Q24 64 44 50Q24 36 22 14H14Z',
      .8),
  StudioShape(
      'Compass arrow', 'Arrows', 'M95 5 62 94 46 55 6 39Z M87 14 45 47 51 51Z'),
  StudioShape('Caret', 'Arrows', 'M4 66 50 21 96 66 78 82 50 55 22 82Z'),
  StudioShape('Fat chevron', 'Arrows', 'M6 5H52L96 50 52 95H6L49 50Z'),
  StudioShape('Double chevron', 'Arrows',
      'M3 15H22L55 50 22 85H3L36 50Z M44 15H63L96 50 63 85H44L77 50Z'),
  StudioShape(
      'Diagonal arrow', 'Arrows', 'M44 7H95V58H73V42L22 94 6 78 58 29H44Z'),
  StudioShape('Swap arrows', 'Arrows',
      'M5 29 28 5V18H91V40H28V52Z M95 72 72 96V83H9V61H72V49Z'),
  StudioShape('Resize arrows', 'Arrows',
      'M9 9H47V23H32L47 38 37 48 23 33V47H9Z M91 91H53V77H68L53 62 63 52 77 67V53H91Z'),
  StudioShape('Pointer with tail', 'Arrows',
      'M7 24H61V6L96 36 61 66V48H31V68H54V92H7Z'),
  StudioShape(
      'Speed streak',
      'Arrows',
      'M35 26H62V10L95 39 62 68V52H35Z M13 36H28V43H13Z M5 53H44V60H5Z M22 68H65V75H22Z',
      1.25),
  StudioShape('Triple caret', 'Arrows',
      'M7 36 50 7 93 36V48L50 23 7 48Z M7 57 50 28 93 57V69L50 44 7 69Z M7 78 50 49 93 78V90L50 65 7 90Z'),
  StudioShape('Comet', 'Accents',
      'M17 44 96 8 64 87Q39 104 19 82Q-1 62 17 44Z M35 50a17 17 0 1 0 0 34a17 17 0 1 0 0 -34Z'),
  StudioShape(
      'Half moon', 'Accents', 'M49 5a45 45 0 0 0 0 90Q36 77 36 50Q36 23 49 5Z'),
  StudioShape('Petal quartet', 'Accents',
      'M50 41Q14 10 33 5Q49 0 50 29Q54 0 68 5Q87 12 59 46Q101 25 96 48Q94 66 63 54Q94 82 75 92Q58 99 51 64Q40 99 24 89Q6 76 37 56Q4 64 4 46Q4 28 50 41Z'),
  StudioShape('Sunrise', 'Accents',
      'M20 63a30 30 0 0 1 60 0Z M5 71H95V78H5Z M16 85H84V91H16Z M46 9H54V27H46Z M10 31 16 25 29 38 23 44Z M84 25 90 31 77 44 71 38Z'),
  StudioShape('Ripple', 'Accents',
      'M50 7a43 43 0 1 0 0 86a43 43 0 1 0 0 -86Z M50 16a34 34 0 1 0 0 68a34 34 0 1 0 0 -68Z M50 28a22 22 0 1 0 0 44a22 22 0 1 0 0 -44Z M50 37a13 13 0 1 0 0 26a13 13 0 1 0 0 -26Z'),
  StudioShape('Bubbles', 'Accents',
      'M35 34a29 29 0 1 0 0 58a29 29 0 1 0 0 -58Z M80 42a16 16 0 1 0 0 32a16 16 0 1 0 0 -32Z M56 7a13 13 0 1 0 0 26a13 13 0 1 0 0 -26Z'),
  StudioShape('Swash', 'Accents',
      'M2 71Q18 44 56 40T97 16Q99 56 56 62Q18 66 2 87Z', 1.6),
  StudioShape('Ink splash', 'Accents',
      'M28 31 18 7 39 23 61 5 65 27 91 13 82 40 98 57 72 63 86 91 59 79 44 96 34 77 10 89 18 65 3 48 25 47Z'),
  StudioShape('Lattice', 'Accents',
      'M5 31 31 5 50 24 69 5 95 31 76 50 95 69 69 95 50 76 31 95 5 69 24 50Z M34 50 50 66 66 50 50 34Z'),
  StudioShape('Plus spark', 'Accents',
      'M45 4H55L61 39 96 45V55L61 61 55 96H45L39 61 4 55V45L39 39Z'),
  StudioShape('Award rosette', 'Badges',
      'M50 5 60 13 72 11 79 21 90 27 87 40 96 52 85 60 85 73 73 78 66 89 53 85 40 93 31 84 18 82 16 69 5 62 11 49 6 35 16 27 21 15 35 17Z'),
  StudioShape('Double ribbon', 'Badges',
      'M10 27H28V17H72V27H90V70H72V84H28V70H10L18 49Z', 1.4),
  StudioShape(
      'Pennant', 'Badges', 'M10 12H93L78 49 93 85H10Z M10 5H3V96H10Z', 1.1),
  StudioShape('Seal tail', 'Badges',
      'M50 5a30 30 0 0 1 29 37L93 92 71 84 59 96 50 64 41 96 29 84 7 92 21 42A30 30 0 0 1 50 5Z'),
  StudioShape('Speech circle', 'Badges',
      'M50 5a44 40 0 1 1 2 80L28 96 32 79A44 40 0 0 1 50 5Z'),
  StudioShape('Caption tag', 'Badges', 'M4 21H96V71H55L36 87V71H4Z', 1.52),
  StudioShape('Stamp frame', 'Frames',
      'M5 12H15V5H26V12H37V5H48V12H59V5H70V12H81V5H92V16H98V31H91V46H98V61H91V76H98V92H82V98H68V91H55V98H42V91H28V98H15V91H4V75H11V60H4V45H11V30H4Z M17 19H83V83H17Z'),
  StudioShape('Offset frame', 'Frames',
      'M5 5H78V24H96V96H23V77H5Z M16 16V66H67V16Z M35 77V85H85V35H78V77Z'),
  StudioShape('Viewfinder', 'Frames',
      'M5 5H36V13H13V36H5Z M64 5H95V36H87V13H64Z M5 64H13V87H36V95H5Z M87 64H95V95H64V87H87Z'),
  StudioShape(
      'Photo corner', 'Frames', 'M6 6H54V17H17V54H6Z M94 94H46V83H83V46H94Z'),
  StudioShape(
      'Polaroid frame', 'Frames', 'M5 4H95V96H5Z M14 13H86V74H14Z', .88),
  StudioShape('Rounded double frame', 'Frames',
      'M4 20Q4 4 20 4H80Q96 4 96 20V80Q96 96 80 96H20Q4 96 4 80Z M11 20V80Q11 89 20 89H80Q89 89 89 80V20Q89 11 80 11H20Q11 11 11 20Z M19 25Q19 19 25 19H75Q81 19 81 25V75Q81 81 75 81H25Q19 81 19 75Z M25 26V74L26 75H74L75 74V26L74 25H26Z'),
];

final _shapesById = {for (final shape in studioShapes) shape.id: shape};
StudioShape? studioShapeById(String id) => _shapesById[id];
final _geometry = <String, Path>{};

Path? studioLibraryShapePath(String id, Rect rect) {
  final value = _shapesById[id]?.path;
  if (value == null) return null;
  final geometry = _geometry.putIfAbsent(
    id,
    () => parseSvgPathData(value)..fillType = PathFillType.evenOdd,
  );
  final transform = Matrix4.identity()
    ..translate(rect.left, rect.top)
    ..scale(rect.width / 100, rect.height / 100);
  return geometry.transform(transform.storage)..fillType = PathFillType.evenOdd;
}
