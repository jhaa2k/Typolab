import 'package:characters/characters.dart';
import 'package:flutter/material.dart';

import 'studio_font_catalog.dart';

class StudioFontPicker extends StatefulWidget {
  const StudioFontPicker({
    super.key,
    required this.family,
    required this.layerText,
    required this.imported,
  });

  // Use an empty result as the explicit action to open the native file picker.
  static const importAction = '';

  final String family;
  final String layerText;
  final List<String> imported;

  @override
  State<StudioFontPicker> createState() => _StudioFontPickerState();
}

class _StudioFontPickerState extends State<StudioFontPicker> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _category = 'All';
  bool _sampleLayer = false;

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _refresh([String? category]) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      if (category != null) _category = category;
    });
  }

  Widget _tile(BuildContext context, StudioFont font) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final checked = font.family == widget.family;
    final ownWords = widget.layerText.trim().replaceAll(RegExp(r'\s+'), ' ');
    final sample = _sampleLayer && ownWords.isNotEmpty
        ? ownWords.characters.take(42).toString()
        : font.sample ?? 'Aa Bb · 123';
    return Semantics(
      selected: checked,
      child: Material(
        color: checked ? colors.primaryContainer : colors.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: checked ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('font-family-${font.family}'),
          onTap: () => Navigator.pop(context, font.family),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    sample,
                    textDirection:
                        !_sampleLayer &&
                            ['Cairo', 'Tajawal'].contains(font.family)
                        ? TextDirection.rtl
                        : null,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: font.family,
                      fontSize: 22,
                      height: 1.25,
                      color: checked
                          ? colors.onPrimaryContainer
                          : colors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        font.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                    if (checked) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: colors.onPrimaryContainer,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fonts = visibleStudioFonts(
      category: _category,
      query: _search.text,
      imported: widget.imported,
    );
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    // The header scrolls too when the keyboard or landscape leaves little height.
    return AnimatedPadding(
      duration: media.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 150),
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: .92,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = switch (constraints.maxWidth) {
                >= 640 when media.textScaler.scale(12) <= 20 => 3,
                >= 345 when media.textScaler.scale(12) <= 19 => 2,
                _ => 1,
              };
              final count = (fonts.length + columns - 1) ~/ columns;
              return CustomScrollView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.manual,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Font library',
                                  style: theme.textTheme.titleLarge,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Use layer text as sample',
                                isSelected: _sampleLayer,
                                icon: const Icon(
                                  Icons.text_fields_outlined,
                                  size: 20,
                                ),
                                selectedIcon: const Icon(
                                  Icons.text_fields_rounded,
                                  size: 20,
                                ),
                                onPressed: () => setState(
                                  () => _sampleLayer = !_sampleLayer,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Import TTF / OTF',
                                icon: const Icon(
                                  Icons.file_upload_outlined,
                                  size: 20,
                                ),
                                onPressed: () => Navigator.pop(
                                  context,
                                  StudioFontPicker.importAction,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Close font library',
                                icon: const Icon(Icons.close_rounded, size: 20),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ],
                          ),
                          TextField(
                            key: const ValueKey('font-library-search'),
                            controller: _search,
                            textInputAction: TextInputAction.search,
                            onChanged: (_) => _refresh(),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: 'Search fonts',
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 19,
                              ),
                              suffixIcon: _search.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Clear font search',
                                      icon: const Icon(Icons.close, size: 17),
                                      onPressed: () {
                                        _search.clear();
                                        _refresh();
                                      },
                                    ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final category in studioFontCategories)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text(category),
                                      showCheckmark: false,
                                      selected: _category == category,
                                      onSelected: (_) => _refresh(category),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            '${fonts.length} fonts  ·  ${bundledStudioFonts.length} bundled offline',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (fonts.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(26),
                        child: Column(
                          children: [
                            const Icon(Icons.font_download_outlined, size: 28),
                            const SizedBox(height: 8),
                            const Text('No matching fonts'),
                            TextButton(
                              onPressed: () {
                                _search.clear();
                                _refresh('All');
                              },
                              child: const Text('Show all fonts'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      sliver: SliverList.builder(
                        itemCount: count,
                        itemBuilder: (context, row) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var c = 0; c < columns; c++) ...[
                                if (c > 0) const SizedBox(width: 8),
                                Expanded(
                                  child: row * columns + c < fonts.length
                                      ? _tile(context, fonts[row * columns + c])
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
