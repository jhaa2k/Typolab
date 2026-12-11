import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Keeps preview editors inside the available viewport rather than sizing their
/// content from the full screen and then adding an AlertDialog's chrome.
class StudioPreviewDialog extends StatelessWidget {
  const StudioPreviewDialog({
    super.key,
    required this.title,
    required this.preview,
    required this.tabs,
    required this.controls,
    required this.onDismiss,
    required this.onApply,
    this.applyLabel = 'Apply changes',
    this.onReset,
    this.onCompare,
    this.comparing = false,
    this.processing = false,
    this.previewAccessory,
  });

  final String title;
  final Widget preview;
  final List<Widget> tabs;
  final Widget controls;
  final VoidCallback? onDismiss, onApply, onReset, onCompare;
  final String applyLabel;
  final bool comparing, processing;
  final Widget? previewAccessory;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final colors = Theme.of(context).colorScheme;
    final usableHeight = math.max(0.0, media.size.height - media.viewInsets.vertical - media.padding.vertical);
    final landscape = media.size.width > media.size.height && media.size.width >= 470;
    final width = landscape ? 660.0 : 460.0;
    final height = math.min(580.0, usableHeight * (landscape ? .90 : .80));
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        key: const ValueKey('studio-dialog-frame'),
        width: width,
        height: height,
        child: LayoutBuilder(builder: (context, constraints) {
          final split = landscape && constraints.maxWidth >= 420;
          final tiny = constraints.maxHeight < 210;
          final veryShort = constraints.maxHeight < 112;
          final showHistogram = previewAccessory != null && constraints.maxHeight >= (split ? 245 : 410);
          Widget previewPane() => Column(
            children: [
              Expanded(
                child: ClipRRect(
                  key: const ValueKey('studio-dialog-preview'),
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox.expand(child: preview),
                ),
              ),
              if (showHistogram) ...[
                const SizedBox(height: 4),
                SizedBox(height: 30, width: double.infinity, child: previewAccessory),
              ],
            ],
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: math.min(49.0, constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(children: [
                    IconButton(
                      tooltip: 'Close $title',
                      onPressed: onDismiss,
                      icon: const Icon(Icons.close, size: 20),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall),
                      ),
                    ),
                    if (onReset != null && constraints.maxWidth >= 242)
                      IconButton(tooltip: 'Reset changes', onPressed: onReset,
                        icon: const Icon(Icons.restart_alt, size: 20)),
                    if (onCompare != null)
                      Semantics(
                        selected: comparing,
                        child: IconButton(tooltip: comparing ? 'Show edited preview' : 'Show original',
                          onPressed: onCompare, isSelected: comparing,
                          icon: const Icon(Icons.compare_outlined, size: 20),
                          selectedIcon: const Icon(Icons.compare, size: 20)),
                      ),
                    IconButton.filledTonal(
                      tooltip: processing ? 'Processing image' : applyLabel,
                      onPressed: onApply,
                      icon: processing
                        ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.check, size: 20),
                    ),
                  ]),
                ),
              ),
              if (!veryShort) ...[
                const Divider(height: 1),
                if (tabs.isNotEmpty || (onReset != null && constraints.maxWidth < 242)) SizedBox(
                  height: 48,
                  child: ListView(
                    key: const ValueKey('studio-dialog-tabs'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      for (final tab in tabs)
                        Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: Center(child: tab)),
                      if (onReset != null && constraints.maxWidth < 242)
                        IconButton(tooltip: 'Reset changes', onPressed: onReset,
                          icon: const Icon(Icons.restart_alt, size: 20)),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(8, 2, 8, tiny ? 4 : 8),
                    child: split
                      ? Row(children: [
                          Expanded(child: previewPane()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: VerticalDivider(width: 1, color: colors.outlineVariant),
                          ),
                          Expanded(child: controls),
                        ])
                      : Column(children: [
                          Expanded(flex: tiny ? 1 : 2, child: previewPane()),
                          const SizedBox(height: 6),
                          Expanded(flex: 3, child: controls),
                        ]),
                  ),
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}
