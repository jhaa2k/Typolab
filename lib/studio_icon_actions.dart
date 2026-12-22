import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'studio_alignment_grid.dart';

/// Compact property actions share the same bordered tiles as alignment.
class StudioIconActions extends StatelessWidget {
  const StudioIconActions({super.key, required this.actions});
  final List<StudioIconAction> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (actions.isEmpty) return const SizedBox.shrink();
      const gap = 8.0;
      final fit = ((box.maxWidth + gap) / (48 + gap)).floor().clamp(1, 4).toInt();
      final rows = (actions.length / fit).ceil();
      final columns = (actions.length / rows).ceil();
      final width = math.min(120.0, (box.maxWidth - gap * (columns - 1)) / columns);
      return Wrap(
        alignment: WrapAlignment.center,
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final action in actions)
            SizedBox(
              width: width,
              height: 48,
              child: IconButton(
                tooltip: action.label,
                isSelected: action.selected,
                onPressed: action.run,
                style: studioTileIconStyle(context, selected: action.selected == true),
                icon: RotatedBox(
                  quarterTurns: action.quarterTurns,
                  child: Icon(action.icon, size: 20),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class StudioIconAction {
  const StudioIconAction(
    this.label,
    this.icon,
    this.run, {
    this.selected,
    this.quarterTurns = 0,
  });
  final String label;
  final IconData icon;
  final VoidCallback? run;
  final bool? selected;
  final int quarterTurns;
}
