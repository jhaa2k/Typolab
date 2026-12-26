import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'studio_raster_export.dart';

typedef StudioExportRequest = (String, int, int, int, bool, double, bool);

class StudioExportSheet extends StatefulWidget {
  const StudioExportSheet({
    super.key,
    required this.width,
    required this.height,
    required this.transparent,
    this.vectorCompatibility,
  });

  final int width, height;
  final bool transparent;
  final String? Function(bool transparent)? vectorCompatibility;

  @override
  State<StudioExportSheet> createState() => _StudioExportSheetState();
}

class _StudioExportSheetState extends State<StudioExportSheet> {
  static const _formats = <String, String>{
    'PNG': 'PNG',
    'JPG': 'JPG',
    'WEBP': 'WebP',
    'PDF': 'PDF',
    'SVG Vector': 'SVG · vectors',
    'SVG Artwork': 'SVG · embedded image',
  };
  String _format = 'PNG';
  double _scale = 1, _quality = 95, _dpi = 300;
  bool _custom = false, _share = false;
  late bool _transparent = widget.transparent;
  late final _w = TextEditingController(text: widget.width.toString());
  late final _h = TextEditingController(text: widget.height.toString());

  @override
  void dispose() {
    _w.dispose();
    _h.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width =
        _custom ? int.tryParse(_w.text) ?? 0 : (widget.width * _scale).round();
    final height =
        _custom ? int.tryParse(_h.text) ?? 0 : (widget.height * _scale).round();
    final vectorIssue = _format == 'SVG Vector' ? widget.vectorCompatibility?.call(_transparent) : null;
    final valid = validStudioOutput(width, height, format: _format);
    final batchValid = validStudioOutput(width, height, format: 'PNG');
    final limit = studioOutputPixelLimit(_format) ~/ 1000000;
    final exceedsEdge =
        width > studioExportMaxEdge || height > studioExportMaxEdge;
    final exceedsPixels = width * height > studioOutputPixelLimit(_format);
    final fit = !valid && width > 0 && height > 0
        ? fitStudioOutput(width, height, _format)
        : null;
    final keyboard = mq.viewInsets.bottom;
    final maxHeight = math.max(
      0.0,
      math.min(630.0, mq.size.height - mq.padding.top - keyboard - 12),
    );
    final highQuality = _format == 'JPG' || _format == 'WEBP';
    const scrollPadding = EdgeInsetsDirectional.fromSTEB(16, 10, 16, 6);

    void submit(String format) => Navigator.of(context).pop((
          format,
          width,
          height,
          _quality.round(),
          format == 'JPG' ? false : _transparent,
          _dpi,
          format != 'Batch' && _share,
        ));

    Widget choice(String label, bool selected, VoidCallback? tap) => ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          labelPadding: const EdgeInsets.symmetric(horizontal: 3),
          onSelected: tap == null ? null : (_) => tap(),
        );

    Widget toggle(String title, bool value, ValueChanged<bool> change) =>
        ListTileTheme(
          data: ListTileTheme.of(context).copyWith(
            minTileHeight: 48,
            minVerticalPadding: 4,
          ),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            visualDensity: VisualDensity.compact,
            title: Text(title),
            value: value,
            onChanged: change,
          ),
        );

    Widget actions() => Row(
          children: [
            IconButton.outlined(
              tooltip: 'Batch export',
              onPressed: batchValid ? () => submit('Batch') : null,
              icon: const Icon(Icons.collections_outlined, size: 20),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Tooltip(
                message: 'Save to device',
                child: FilledButton.icon(
                  key: const ValueKey('save-export'),
                  onPressed: valid && vectorIssue == null ? () => submit(_format) : null,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  icon: const Icon(Icons.download_outlined, size: 19),
                  label: const Text(
                    'Save',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ],
        );

    Widget field(String name, TextEditingController controller) =>
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          decoration: InputDecoration(
            labelText: name,
            suffixText: 'px',
            isDense: true,
          ),
          onChanged: (_) => setState(() {}),
        );

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (maxHeight >= 168)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Export artwork',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close export',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                ),
              if (maxHeight >= 168) const Divider(height: 1),
              Flexible(
                child: SingleChildScrollView(
                  padding: scrollPadding,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        value: _format,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Format',
                          isDense: true,
                          contentPadding: EdgeInsetsDirectional.fromSTEB(
                            12,
                            8,
                            8,
                            8,
                          ),
                        ),
                        items: _formats.entries
                            .map(
                              (entry) => DropdownMenuItem(
                                value: entry.key,
                                child: Text(
                                  entry.value,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (next) {
                          if (next != null) setState(() => _format = next);
                        },
                      ),
                      if (_format.startsWith('SVG'))
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _format == 'SVG Vector'
                                ? 'Editable shapes, gradients and straight text as font-independent vector outlines. Photos and advanced text/effects require SVG · embedded image.'
                                : 'Preserves appearance with an embedded PNG. Not editable vectors.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      if (vectorIssue != null)
                        Padding(padding:const EdgeInsets.only(top:6),child:Text('Vector export unavailable: $vectorIssue. Choose SVG · embedded image to preserve appearance.',style:theme.textTheme.bodySmall?.copyWith(color:colors.error))),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Output size',
                            style: theme.textTheme.labelLarge,
                          ),
                          Text(
                            '$width × $height pixels',
                            key: const ValueKey('export-pixel-size'),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: valid ? colors.primary : colors.error,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Limit: $limit MP · 8,192 px per edge',
                        style: theme.textTheme.bodySmall,
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 0,
                        children: [
                          for (final scale in [1.0, 2.0, 3.0, 4.0])
                            choice(
                              '${scale.toInt()}×',
                              !_custom && _scale == scale,
                              () => setState(() {
                                _scale = scale;
                                _custom = false;
                              }),
                            ),
                        ],
                      ),
                      toggle('Custom output dimensions', _custom, (value) {
                        setState(() {
                          if (value) {
                            _w.text = width.toString();
                            _h.text = height.toString();
                          }
                          _custom = value;
                        });
                      }),
                      if (_custom)
                        Row(
                          children: [
                            Expanded(child: field('Width', _w)),
                            const SizedBox(width: 8),
                            Expanded(child: field('Height', _h)),
                          ],
                        ),
                      if (!valid)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            width < 1 || height < 1
                                ? 'Enter a width and height above zero.'
                                : exceedsEdge && exceedsPixels
                                ? 'Exceeds both the pixel count and edge limits.'
                                : exceedsEdge
                                ? 'An edge exceeds 8,192 px.'
                                : 'Output exceeds $limit MP.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.error,
                            ),
                          ),
                        ),
                      if (fit != null)
                        OutlinedButton.icon(
                          onPressed: () => setState(() {
                            _custom = true;
                            _w.text = fit.width.toString();
                            _h.text = fit.height.toString();
                          }),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(Icons.fit_screen_outlined, size: 17),
                          label: Text(
                            'Largest safe size: ${fit.width} × ${fit.height}',
                          ),
                        ),
                      if (highQuality) ...[
                        Text(
                          'Quality · ${_quality.round()}%',
                          style: theme.textTheme.labelLarge,
                        ),
                        Slider(
                          min: 10,
                          max: 100,
                          value: _quality,
                          onChanged: (value) =>
                              setState(() => _quality = value),
                        ),
                      ],
                      if (_format == 'PDF') ...[
                        Text(
                          'Print resolution',
                          style: theme.textTheme.labelLarge,
                        ),
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final dpi in [72.0, 150.0, 300.0, 600.0])
                              choice(
                                '${dpi.toInt()} dpi',
                                _dpi == dpi,
                                () => setState(() => _dpi = dpi),
                              ),
                          ],
                        ),
                        Text(
                          '${(width / _dpi).toStringAsFixed(2)} × ${(height / _dpi).toStringAsFixed(2)} in',
                        ),
                      ],
                      if (_format != 'JPG')
                        toggle(
                          'Transparent background',
                          _transparent,
                          (value) => setState(() => _transparent = value),
                        ),
                      toggle(
                        'Share after saving',
                        _share,
                        (value) => setState(() => _share = value),
                      ),
                      if (maxHeight < 110) actions(),
                    ],
                  ),
                ),
              ),
              if (maxHeight >= 110) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 8),
                  child: actions(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
