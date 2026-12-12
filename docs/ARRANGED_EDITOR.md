# TypoLab 5.1: Arranged editor

- **Undo and Redo** stay visible in the top toolbar while the bottom tools
  scroll. They dim when no edit is available. They are not duplicated below.
- **Add** and **Quick** are pinned beside a single horizontal bottom strip.
  The strip includes **Presets** and **Guides** without removing the existing
  editor tabs. Quick also opens the palette, contact sheet, fit-canvas action,
  deselection and project-version save.
- **Text presets** are searchable and grouped. Applying one edits the selected
  unlocked text without replacing what it says. With no editable text selected,
  it creates a new text layer. The result remains editable and is one undo step.
- **Precise spacing** in Quick or Move arranges two or more visible, unlocked
  selected layers. It measures the transformed outside edges, supports equal or
  exact horizontal or vertical gaps, and previews anchors, order, cross-axis
  alignment, and optional deliberate overlap before applying. It moves layers
  instead of flattening or rescaling them. Reset 3D tilt before precise spacing.
- Property tiles retain uniform sizes and a consistent gap. Only one section
  opens at a time, even after filtering. The inspector header can collapse
  that section or hide the entire inspector.
