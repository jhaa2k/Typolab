import 'package:flutter/material.dart';

/// Compact alignment actions retain their spoken labels and long-press help.
class StudioIconActions extends StatelessWidget {
  const StudioIconActions({super.key, required this.actions});
  final List<StudioIconAction> actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final action in actions)
          IconButton(
            tooltip: action.label,
            isSelected: action.selected,
            onPressed: action.run,
            style: IconButton.styleFrom(
              minimumSize: const Size.square(48),
              padding: const EdgeInsets.all(10),
              backgroundColor: action.selected == true
                  ? colors.primaryContainer
                  : colors.surfaceContainerHighest,
              foregroundColor: action.selected == true
                  ? colors.onPrimaryContainer
                  : colors.onSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: Icon(action.icon, size: 20),
          ),
      ],
    );
  }
}
class StudioIconAction {
  const StudioIconAction(this.label, this.icon, this.run, {this.selected});
  final String label;
  final IconData icon;
  final VoidCallback? run;
  final bool? selected;
}

