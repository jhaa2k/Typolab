import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'model.dart';
import 'renderer.dart';
import 'stickers.dart';
import 'studio_shape_library.dart';

/// Shared, lazy, accessible presentation for the two offline vector libraries.
class StudioAssetPicker extends StatefulWidget {
  const StudioAssetPicker({super.key, required this.stickers});
  final bool stickers;
  @override
  State<StudioAssetPicker> createState() => _StudioAssetPickerState();
}

class _StudioAssetPickerState extends State<StudioAssetPicker> {
  String _category = 'All';
  String _query = '';
  final _search = TextEditingController();
  final _grid = ScrollController();

  @override
  void dispose() {
    _search.dispose();
    _grid.dispose();
    super.dispose();
  }

  void _filter({String? category, String? query}) {
    setState(() {
      if (category != null) _category = category;
      if (query != null) _query = query;
    });
    if (_grid.hasClients) _grid.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.stickers ? 'Stickers' : 'Shapes';
    final items = widget.stickers
        ? [
            for (final sticker in studioStickers)
              (
                sticker.id,
                sticker.label,
                sticker.category,
                StudioStickerPainter(sticker) as CustomPainter,
              ),
          ]
        : [
            for (final shape in studioShapes)
              (
                shape.id,
                shape.id,
                shape.category,
                _ShapeThumbnail(shape, Theme.of(context).colorScheme.primary)
                    as CustomPainter,
              ),
          ];
    final categories = ['All', ...items.map((e) => e.$3).toSet()];
    final words = _query
        .toLowerCase()
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty);
    final filtered = items
        .where((e) {
          final searchable = '${e.$2} ${e.$3}'.toLowerCase();
          return (_category == 'All' || e.$3 == _category) &&
              words.every(searchable.contains);
        })
        .toList(growable: false);
    final colors = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    final height = math.max(
      0.0,
      media.size.height -
          media.padding.vertical -
          media.viewInsets.vertical -
          24,
    );
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 580,
        height: math.min(570, height),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 285;
            if (constraints.maxHeight < 132) {
              return TextButton.icon(
                onPressed: () => FocusScope.of(context).unfocus(),
                icon: const Icon(Icons.keyboard_hide_outlined),
                label: const Text('Hide keyboard'),
              );
            }
            final columns = math.max(2, (constraints.maxWidth / 101).floor());
            final fontScale = MediaQuery.textScalerOf(context).scale(12) / 12;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 2, 4, 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            label,
                            style: Theme.of(context).textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      Text(
                        '${filtered.length} / ${items.length}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      IconButton(
                        tooltip: 'Close $label',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => _filter(query: v),
                    decoration: InputDecoration(
                      isDense: true,
                      constraints: const BoxConstraints(minHeight: 48),
                      hintText: 'Search ${label.toLowerCase()}',
                      prefixIcon: const Icon(Icons.search, size: 18),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear asset search',
                              onPressed: () {
                                _search.clear();
                                _filter(query: '');
                              },
                              icon: const Icon(Icons.close, size: 18),
                            ),
                    ),
                  ),
                ),
                if (!compact)
                  SizedBox(
                    height: 50,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return Center(
                          child: ChoiceChip(
                            label: Text(category),
                            selected: _category == category,
                            showCheckmark: false,
                            onSelected: (_) => _filter(category: category),
                          ),
                        );
                      },
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemCount: categories.length,
                    ),
                  ),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: TextButton.icon(
                            onPressed: () {
                              _search.clear();
                              _filter(category: 'All', query: '');
                            },
                            icon: const Icon(Icons.restart_alt),
                            label: const Text('No matches · Reset filters'),
                          ),
                        )
                      : GridView.builder(
                          controller: _grid,
                          padding: EdgeInsets.fromLTRB(
                            10,
                            compact ? 6 : 1,
                            10,
                            10,
                          ),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: 7,
                                crossAxisSpacing: 7,
                                mainAxisExtent:
                                    102 + math.max(0, fontScale - 1) * 34,
                              ),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            return Tooltip(
                              message: 'Add ${item.$2}',
                              excludeFromSemantics: true,
                              child: Semantics(
                                button: true,
                                label: 'Add ${item.$2}',
                                onTap: () => Navigator.pop(context, item.$1),
                                child: ExcludeSemantics(
                                  child: Material(
                                    color: colors.surfaceContainerHigh,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13),
                                      side: BorderSide(
                                        color: colors.outlineVariant,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: () =>
                                          Navigator.pop(context, item.$1),
                                      child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            CustomPaint(
                                              painter: item.$4,
                                              size: const Size.square(40),
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              item.$2,
                                              textAlign: TextAlign.center,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ShapeThumbnail extends CustomPainter {
  _ShapeThumbnail(this.shape, this.tint);
  final StudioShape shape;
  final Color tint;
  static final _renderer = StudioRenderer(Project(), {});

  @override
  void paint(Canvas canvas, Size size) {
    final fit = size.shortestSide * .79;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: fit * math.min(1, shape.aspect),
      height: fit * math.min(1, 1 / shape.aspect),
    );
    final path = _renderer.shape(
      Layer('preview', 'shape', shape.id, 0, 0)..shape = shape.id,
      rect,
    );
    canvas.drawPath(path, Paint()..color = tint.withValues(alpha: .34));
    canvas.drawPath(
      path,
      Paint()
        ..color = tint
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _ShapeThumbnail previous) =>
      shape != previous.shape || tint != previous.tint;
}
