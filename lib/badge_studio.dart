import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'model.dart';
import 'renderer.dart';
import 'studio_color_picker.dart';
import 'studio_preview_dialog.dart';

enum BadgeSilhouette {
  seal('Round seal', 'Circle', 1, Icons.circle_outlined),
  wide('Wide label', 'Rectangle', .52, Icons.label_outline),
  crest('Crest', 'Shield', 1.12, Icons.shield_outlined),
  pop('Starburst', 'Burst', 1, Icons.flare_outlined);

  const BadgeSilhouette(this.label, this.shape, this.aspect, this.icon);
  final String label, shape;
  final double aspect;
  final IconData icon;
}

enum BadgeEmblem {
  none('None', '', Icons.block),
  star('Star', 'Star', Icons.star_border),
  diamond('Diamond', 'Diamond', Icons.diamond_outlined),
  heart('Heart', 'Heart', Icons.favorite_border);

  const BadgeEmblem(this.label, this.shape, this.icon);
  final String label, shape;
  final IconData icon;
}

class BadgeDesign {
  const BadgeDesign({
    this.silhouette = BadgeSilhouette.seal,
    this.emblem = BadgeEmblem.star,
    this.title = 'MADE LOCAL',
    this.caption = 'EST. 2026',
    this.family = 'Poppins',
    this.face = 0xff233a2b,
    this.ink = 0xfffaf4e0,
    this.trim = 0xffb9f56a,
    this.width = .65,
    this.border = .035,
    this.inlay = true,
    this.inset = .10,
    this.titleScale = 1,
    this.tracking = 1,
    this.ornamentScale = 1,
    this.x = .5,
    this.y = .5,
    this.group = true,
  });
  final BadgeSilhouette silhouette;
  final BadgeEmblem emblem;
  final String title, caption, family;
  final int face, ink, trim;
  final double width, border, inset, titleScale, tracking, ornamentScale, x, y;
  final bool inlay, group;

  int get layerCount =>
      2 +
      (border > 0 ? 1 : 0) +
      (inlay ? 1 : 0) +
      (caption.trim().isNotEmpty ? 1 : 0) +
      (emblem == BadgeEmblem.none ? 0 : 1);
}

const _badgePalettes = [
  ('Heritage', 0xff233a2b, 0xfffaf4e0, 0xffb9f56a),
  ('Carbon', 0xff1d222c, 0xfffcfdff, 0xffacbbff),
  ('Ink press', 0xfff7ecd9, 0xff252626, 0xffa42e37),
  ('Night arcade', 0xff221b38, 0xffffecfc, 0xffff95e8),
  ('Surf club', 0xff103f4d, 0xffe7fcff, 0xff73e2d5),
  ('Hot foil', 0xff271a1b, 0xfffcf1d7, 0xfff3bc67),
];

/// Produces normal shapes and text. No embedded bitmaps or new project format.
List<Layer> buildBadge(
  Project project,
  BadgeDesign design,
  String Function() id,
) {
  if (math.min(project.width, project.height) < 128 ||
      project.layers.length + design.layerCount > 200 ||
      design.title.trim().isEmpty ||
      design.title.characters.length > 32 ||
      design.caption.characters.length > 36 ||
      design.title.length > 256 ||
      design.caption.length > 288 ||
      [
        design.width,
        design.border,
        design.inset,
        design.titleScale,
        design.tracking,
        design.ornamentScale,
        design.x,
        design.y,
      ].any((value) => !value.isFinite)) {
    throw const FormatException(
      'Use a canvas of 128 px or more, a title, and enough free layer slots.',
    );
  }
  final aspect = design.silhouette.aspect;
  final w = math.min(project.width.toDouble(), project.height / aspect) *
      design.width.clamp(.38, .92);
  final h = w * aspect;
  final x = w / 2 + (project.width - w) * design.x.clamp(0, 1);
  final y = h / 2 + (project.height - h) * design.y.clamp(0, 1);
  final group = design.group ? id() : '';
  final engine = StudioRenderer(project, const {});
  Layer shape(
    String name,
    String kind,
    double cx,
    double cy,
    double sw,
    double sh,
    int fill,
  ) =>
      Layer(id(), 'shape', name, cx, cy)
        ..group = group
        ..shape = kind
        ..w = sw
        ..h = sh
        ..fill = fill;
  final rim = design.border.clamp(0, .13) * math.min(w, h);
  final spacing = design.inset.clamp(.06, .18) * math.min(w, h);
  final rounded = design.silhouette == BadgeSilhouette.wide;
  final base = shape(
    'Badge · Rim',
    design.silhouette.shape,
    x,
    y,
    w,
    h,
    design.border > 0 ? design.trim : design.face,
  );
  if (rounded) base.radius = h * .25;
  final layers = <Layer>[base];
  // The base itself is the face when the rim is off. Keep the inset layer count exact.
  final face = shape(
    'Badge · Face',
    design.silhouette.shape,
    x,
    y,
    w - rim * 2,
    h - rim * 2,
    design.face,
  );
  if (rounded) face.radius = math.max(0, h * .25 - rim);
  if (design.border > 0) {
    layers.add(face);
  } else {
    base.name = face.name;
  }
  if (design.inlay) {
    final line = shape(
      'Badge · Inlay',
      design.silhouette.shape,
      x,
      y,
      w - 2 * (rim + spacing),
      h - 2 * (rim + spacing),
      0,
    );
    line.stroke = (w * .004).clamp(1, 24).toDouble();
    line.strokeColor = design.trim;
    if (rounded) line.radius = math.max(0, h * .25 - rim - spacing);
    layers.add(line);
  }
  final hasCaption = design.caption.trim().isNotEmpty;
  final hasEmblem = design.emblem != BadgeEmblem.none;
  final raised = design.silhouette == BadgeSilhouette.crest ? -.09 : 0.0;
  final short = design.silhouette == BadgeSilhouette.wide;
  final textW =
      (w - 2 * (rim + (design.inlay ? spacing : 0))) * (short ? .86 : .75);
  Layer text(
    String name,
    String value,
    double centerY,
    double size,
    double width,
    int ink,
    int weight,
    double tracking,
  ) {
    final layer = Layer(id(), 'text', name, x, centerY)
      ..group = group
      ..text = value.trim()
      ..font = design.family
      ..size = size.clamp(8, 600).toDouble()
      ..fill = ink
      ..weight = weight
      ..leading = 1
      ..extra['box'] = 'Auto width'
      ..spacing = tracking;
    final painter = engine.textPainter(layer, layer.text);
    if (painter.width > width) {
      layer.scale = (width / painter.width).clamp(.05, 1).toDouble();
    }
    painter.dispose();
    return layer;
  }

  if (hasEmblem) {
    final s = math.min(h, w) *
        (short ? .14 : .13) *
        design.ornamentScale.clamp(.65, 1.35);
    final mark = shape(
      'Badge · Emblem',
      design.emblem.shape,
      x,
      y + (raised - .25) * h,
      s,
      s,
      design.trim,
    );
    layers.add(mark);
  }
  layers.add(
    text(
      'Badge · Title',
      design.title,
      y + (raised + (hasCaption ? -.02 : .035)) * h,
      h * .18 * design.titleScale.clamp(.7, 1.3),
      textW,
      design.ink,
      7,
      design.tracking.clamp(0, 1).toDouble() * w * .005,
    ),
  );
  if (hasCaption) {
    layers.add(
      text(
        'Badge · Caption',
        design.caption,
        y + (raised + .19) * h,
        h * .092,
        textW * .94,
        design.ink,
        4,
        design.tracking.clamp(0, 1).toDouble() * w * .005,
      ),
    );
  }
  return layers;
}

class BadgeStudioDialog extends StatefulWidget {
  const BadgeStudioDialog({super.key, required this.document});
  final Project document;

  @override
  State<BadgeStudioDialog> createState() => _BadgeStudioDialogState();
}

class _BadgeStudioDialogState extends State<BadgeStudioDialog> {
  final title = TextEditingController(text: 'MADE LOCAL');
  final caption = TextEditingController(text: 'EST. 2026');
  BadgeSilhouette silhouette = BadgeSilhouette.seal;
  BadgeEmblem emblem = BadgeEmblem.star;
  String family = 'Poppins';
  int face = _badgePalettes.first.$2;
  int ink = _badgePalettes.first.$3;
  int trim = _badgePalettes.first.$4;
  double size = .65,
      border = .035,
      inset = .10,
      titleScale = 1,
      tracking = 1,
      emblemSize = 1,
      x = .5,
      y = .5;
  bool inlay = true, group = true;
  int tab = 0;

  @override
  void dispose() {
    title.dispose();
    caption.dispose();
    super.dispose();
  }

  BadgeDesign get design => BadgeDesign(
        silhouette: silhouette,
        emblem: emblem,
        title: title.text,
        caption: caption.text,
        family: family,
        face: face,
        ink: ink,
        trim: trim,
        width: size,
        border: border,
        inset: inset,
        inlay: inlay,
        titleScale: titleScale,
        tracking: tracking,
        ornamentScale: emblemSize,
        x: x,
        y: y,
        group: group,
      );

  Widget slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> set,
  ) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$label · ${(value * 100).round()}%',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          Slider(
            semanticFormatterCallback: (v) => '$label ${(v * 100).round()}%',
            min: min,
            max: max,
            value: value,
            onChanged: (v) => setState(() => set(v)),
          ),
        ],
      );

  Widget color(String label, int value, ValueChanged<int> set) => ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        trailing: DecoratedBox(
          decoration: BoxDecoration(
            color: Color(value),
            shape: BoxShape.circle,
            border: Border.all(color: Theme.of(context).colorScheme.outline),
          ),
          child: const SizedBox.square(dimension: 25),
        ),
        onTap: () async {
          final result = await showDialog<int>(
            context: context,
            builder: (_) =>
                StudioColorDialog(title: label, initial: Color(value)),
          );
          if (mounted && result != null) setState(() => set(result));
        },
      );

  @override
  Widget build(BuildContext context) {
    final project = widget.document;
    final value = design;
    final preview = Project()
      ..width = project.width
      ..height = project.height
      ..bg = project.bg
      ..transparent = project.transparent;
    var message = '';
    try {
      var next = 0;
      preview.layers = buildBadge(
        preview,
        value,
        () => 'badge-preview-${next++}',
      );
      if (project.layers.length + preview.layers.length > 200) {
        message =
            'Free up ${project.layers.length + preview.layers.length - 200} layer slot(s).';
      }
    } on FormatException catch (_) {
      message = title.text.trim().isEmpty
          ? 'Enter a badge title.'
          : 'Use a canvas of at least 128 px and keep text within the limits.';
    }
    return StudioPreviewDialog(
      title: 'Badge Studio',
      preview: CustomPaint(painter: _BadgePreview(preview)),
      tabs: [
        for (final (i, name) in ['Design', 'Type', 'Placement'].indexed)
          ChoiceChip(
            label: Text(name),
            selected: tab == i,
            onSelected: (_) => setState(() => tab = i),
          ),
      ],
      controls: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (message.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (tab == 0) ...[
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final s in BadgeSilhouette.values)
                    ChoiceChip(
                      label: Text(s.label),
                      avatar: Icon(s.icon, size: 16),
                      selected: s == silhouette,
                      onSelected: (_) => setState(() => silhouette = s),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final p in _badgePalettes)
                    FilterChip(
                      label: Text(p.$1),
                      showCheckmark: false,
                      avatar: CircleAvatar(backgroundColor: Color(p.$2)),
                      selected: p.$2 == face && p.$3 == ink && p.$4 == trim,
                      onSelected: (_) => setState(() {
                        face = p.$2;
                        ink = p.$3;
                        trim = p.$4;
                      }),
                    ),
                ],
              ),
              color('Badge face', face, (v) => face = v),
              color('Text ink', ink, (v) => ink = v),
              color('Rim & emblem color', trim, (v) => trim = v),
              slider('Rim thickness', border, 0, .13, (v) => border = v),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Inner keyline'),
                value: inlay,
                onChanged: (v) => setState(() => inlay = v),
              ),
              if (inlay)
                slider('Keyline inset', inset, .06, .18, (v) => inset = v),
            ],
            if (tab == 1) ...[
              TextField(
                key: const ValueKey('badge-title'),
                controller: title,
                maxLength: 32,
                decoration: const InputDecoration(labelText: 'Title'),
                onChanged: (_) => setState(() {}),
              ),
              TextField(
                controller: caption,
                maxLength: 36,
                decoration: const InputDecoration(
                  labelText: 'Caption (optional)',
                ),
                onChanged: (_) => setState(() {}),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final f in [
                    ('Poppins', 'Sans'),
                    ('serif', 'Serif'),
                    ('monospace', 'Mono'),
                  ])
                    ChoiceChip(
                      label: Text(f.$2),
                      selected: family == f.$1,
                      onSelected: (_) => setState(() => family = f.$1),
                    ),
                ],
              ),
              slider('Title scale', titleScale, .7, 1.3, (v) => titleScale = v),
              slider('Letter spacing', tracking, 0, 1, (v) => tracking = v),
              Wrap(
                spacing: 4,
                children: [
                  for (final e in BadgeEmblem.values)
                    IconButton(
                      tooltip: 'Emblem: ${e.label}',
                      isSelected: emblem == e,
                      onPressed: () => setState(() => emblem = e),
                      style: IconButton.styleFrom(
                        backgroundColor: emblem == e
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                      ),
                      icon: Icon(e.icon),
                    ),
                ],
              ),
              if (emblem != BadgeEmblem.none)
                slider(
                  'Emblem size',
                  emblemSize,
                  .65,
                  1.35,
                  (v) => emblemSize = v,
                ),
            ],
            if (tab == 2) ...[
              slider('Badge size', size, .38, .92, (v) => size = v),
              slider('Horizontal position', x, 0, 1, (v) => x = v),
              slider('Vertical position', y, 0, 1, (v) => y = v),
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  x = .5;
                  y = .5;
                }),
                icon: const Icon(Icons.center_focus_strong),
                label: const Text('Center badge'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Group badge layers'),
                value: group,
                onChanged: (v) => setState(() => group = v),
              ),
            ],
          ],
        ),
      ),
      onDismiss: () => Navigator.pop(context),
      onApply: message.isEmpty ? () => Navigator.pop(context, value) : null,
      applyLabel: 'Add badge',
    );
  }
}

class _BadgePreview extends CustomPainter {
  const _BadgePreview(this.project);
  final Project project;

  @override
  void paint(Canvas canvas, Size size) {
    final zoom = math.min(
      size.width / project.width,
      size.height / project.height,
    );
    if (!zoom.isFinite || zoom <= 0) return;
    canvas.save();
    canvas.translate(
      (size.width - project.width * zoom) / 2,
      (size.height - project.height * zoom) / 2,
    );
    canvas.scale(zoom);
    StudioRenderer(
      project,
      const {},
      preview: true,
      previewZoom: zoom,
    ).paint(canvas, checker: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BadgePreview oldDelegate) =>
      oldDelegate.project != project;
}
