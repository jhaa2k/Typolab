import 'package:flutter/material.dart';

import 'studio_alignment_grid.dart';

/// Compact property actions share the same bordered tiles as alignment.
class StudioIconActions extends StatelessWidget {
  const StudioIconActions({super.key, required this.actions});
  final List<StudioIconAction> actions;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final action in actions)
        SizedBox.square(
          dimension: 48,
          child: IconButton(
            tooltip: action.label,
            isSelected: action.selected,
            onPressed: action.run,
            style: studioTileIconStyle(
              context,
              selected: action.selected == true,
            ),
            icon: RotatedBox(
              quarterTurns: action.quarterTurns,
              child: Icon(action.icon, size: 20),
            ),
          ),
        ),
    ],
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
