import 'package:flutter/material.dart';

typedef StudioSheetAction = (String, IconData, VoidCallback?);

/// The same sizing and interaction treatment for every editor command sheet.
class StudioToolSheet extends StatefulWidget {
  const StudioToolSheet({
    super.key,
    required this.title,
    required this.actions,
    this.searchable = false,
    this.scrollKey,
    this.emptyText = 'No actions match this search.',
  });

  final String title;
  final List<StudioSheetAction> actions;
  final bool searchable;
  final Key? scrollKey;
  final String emptyText;

  @override
  State<StudioToolSheet> createState() => _StudioToolSheetState();
}

class _StudioToolSheetState extends State<StudioToolSheet> {
  String query = '';
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = (MediaQuery.sizeOf(context).height * .75)
        .clamp(0.0, 580.0)
        .toDouble();
    final words = query.trim().toLowerCase().split(RegExp(r'\s+'));
    final matches = [
      for (final action in widget.actions)
        if (words.every(action.$1.toLowerCase().contains)) action,
    ];
    final heading = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 6, 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.title,
              style: theme.textTheme.titleMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, size: 20),
          ),
        ],
      ),
    );
    final input = Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: TextField(
        controller: search,
        onChanged: (value) => setState(() => query = value),
        style: theme.textTheme.bodyMedium,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search, size: 19),
          hintText: 'Find a tool',
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          suffixIcon: query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear tool search',
                  onPressed: () => setState(() {
                    search.clear();
                    query = '';
                  }),
                  icon: const Icon(Icons.close, size: 18),
                ),
        ),
      ),
    );
    final rows = [
      if (matches.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(widget.emptyText),
        ),
      for (final action in matches) _actionRow(theme, colors, action),
    ];
    Widget scroll(List<Widget> children) => SingleChildScrollView(
      key: widget.scrollKey,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: LayoutBuilder(
            builder: (context, size) {
              // The keyboard can leave very little vertical room in landscape.
              // In that case the header and search must scroll with the list.
              if (size.maxHeight < (widget.searchable ? 176 : 108)) {
                return scroll([heading, if (widget.searchable) input, ...rows]);
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  if (widget.searchable) input,
                  Flexible(child: scroll(rows)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _actionRow(
    ThemeData theme,
    ColorScheme colors,
    StudioSheetAction action,
  ) {
    final (label, icon, run) = action;
    final danger = label.startsWith('Delete ');
    return ListTile(
      dense: true,
      minTileHeight: 48,
      minLeadingWidth: 22,
      horizontalTitleGap: 10,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(10, 0, 10, 0),
      leading: Icon(icon, size: 20),
      title: Text(
        label,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: run == null
              ? colors.onSurface.withOpacity(.38)
              : danger
              ? colors.error
              : null,
        ),
      ),
      iconColor: danger && run != null ? colors.error : null,
      enabled: run != null,
      onTap: run == null ? null : () => Navigator.pop(context, run),
    );
  }
}
