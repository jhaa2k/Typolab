import 'package:flutter/material.dart';
import 'studio_color_picker.dart';
import 'workspace_tools.dart';

/// Local preferences only. Artwork colors and per-document properties are not modified.
class StudioSettingsScreen extends StatefulWidget {
  const StudioSettingsScreen(
      {super.key, required this.initial, required this.onChanged});
  final WorkspacePreferences initial;
  final ValueChanged<WorkspacePreferences> onChanged;

  @override
  State<StudioSettingsScreen> createState() => _StudioSettingsScreenState();
}

class _StudioSettingsScreenState extends State<StudioSettingsScreen> {
  late WorkspacePreferences value = widget.initial;
  static const swatches = <(String, int)>[
    ('Lime', 0xffb9f56a),
    ('Sky', 0xff5abaf8),
    ('Lavender', 0xffac92ff),
    ('Rose', 0xfffa8da7),
    ('Amber', 0xfff5aa57),
    ('Mint', 0xff50cab1),
  ];

  void update(WorkspacePreferences next) {
    setState(() => value = next);
    widget.onChanged(next);
  }

  Widget card(String title, IconData icon, List<Widget> children) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(icon, size: 19, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
          ]),
          const SizedBox(height: 10),
          ...children,
        ]),
      ),
    );
  }

  Widget flag(
          String label, IconData icon, bool on, ValueChanged<bool> changed) =>
      SwitchListTile(
        secondary: Icon(icon, size: 19),
        title: Text(label),
        contentPadding: const EdgeInsets.symmetric(horizontal: 2),
        value: on,
        onChanged: changed,
      );

  Widget choice(String label, IconData icon, String selected,
          List<String> items, ValueChanged<String> changed) =>
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 2),
        leading: Icon(icon, size: 19),
        title: Text(label),
        subtitle: Text(selected),
        trailing: const Icon(Icons.chevron_right, size: 18),
        onTap: () async {
          final result = await showDialog<String>(
            context: context,
            builder: (ctx) => SimpleDialog(
              title: Text(label),
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                for (final item in items)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, item),
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 40),
                        child: Row(children: [
                          Expanded(child: Text(item)),
                          if (item == selected)
                            const Icon(Icons.check, size: 18),
                        ])),
                  ),
              ],
            ),
          );
          if (mounted && result != null) changed(result);
        },
      );

  Future<void> customAccent() async {
    final color = await showDialog<int>(
        context: context,
        builder: (_) => StudioColorDialog(
              title: 'Custom accent',
              initial: Color(value.accentColor),
              recent: const [],
            ));
    if (mounted && color != null)
      update(value.copyWith(accentColor: color | 0xff000000));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
          top: false,
          child: Center(
              child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              key: const ValueKey('studio-settings-list'),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              children: [
                card('Appearance', Icons.palette_outlined, [
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final item in const [
                      (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
                      (ThemeMode.light, 'Light', Icons.light_mode_outlined),
                      (ThemeMode.system, 'System', Icons.devices_outlined),
                    ])
                      ChoiceChip(
                        label: Text(item.$2),
                        avatar: Icon(item.$3, size: 17),
                        selected: value.theme == item.$1,
                        showCheckmark: false,
                        onSelected: (_) =>
                            update(value.copyWith(theme: item.$1)),
                      ),
                  ]),
                  const SizedBox(height: 12),
                  Text('Accent colour', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  Wrap(spacing: 4, runSpacing: 4, children: [
                    for (final item in swatches)
                      Tooltip(
                        message: '${item.$1} accent',
                        excludeFromSemantics: true,
                        child: Semantics(
                          button: true,
                          selected: value.accentColor == item.$2,
                          label: '${item.$1} accent',
                          onTap: () =>
                              update(value.copyWith(accentColor: item.$2)),
                          child: ExcludeSemantics(
                              child: InkResponse(
                            onTap: () =>
                                update(value.copyWith(accentColor: item.$2)),
                            radius: 24,
                            child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Center(
                                    child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(item.$2)),
                                  child: value.accentColor == item.$2
                                      ? const Icon(Icons.check,
                                          size: 18, color: Colors.black87)
                                      : null,
                                ))),
                          )),
                        ),
                      ),
                    IconButton(
                        tooltip: 'Custom accent',
                        onPressed: customAccent,
                        icon: const Icon(Icons.colorize_outlined, size: 20)),
                  ]),
                  const SizedBox(height: 4),
                  Text('Interface only. Artwork colours stay as they are.',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant)),
                ]),
                card('Workspace', Icons.space_dashboard_outlined, [
                  choice(
                      'Workspace layout',
                      Icons.view_agenda_outlined,
                      value.density,
                      const ['Canvas first', 'Balanced', 'Controls first'],
                      (v) => update(value.copyWith(density: v))),
                  flag(
                      'Layer thumbnails',
                      Icons.image_outlined,
                      value.thumbnails,
                      (v) => update(value.copyWith(thumbnails: v))),
                  flag(
                      'Layer actions in toolbar',
                      Icons.more_horiz,
                      value.quickActions,
                      (v) => update(value.copyWith(quickActions: v))),
                  flag('Grid', Icons.grid_4x4, value.grid,
                      (v) => update(value.copyWith(grid: v))),
                  flag('Snapping', Icons.control_camera_outlined, value.snap,
                      (v) => update(value.copyWith(snap: v))),
                  flag('Show snap guides', Icons.straighten, value.guides,
                      (v) => update(value.copyWith(guides: v))),
                  choice(
                      'Colour vision preview',
                      Icons.visibility_outlined,
                      value.vision,
                      const [
                        'Normal',
                        'Protanopia',
                        'Deuteranopia',
                        'Tritanopia',
                        'Grayscale'
                      ],
                      (v) => update(value.copyWith(vision: v))),
                ]),
                card('Saving & preferences', Icons.save_outlined, [
                  flag('Auto-save', Icons.history, value.autoSave,
                      (v) => update(value.copyWith(autoSave: v))),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 2),
                    leading: const Icon(Icons.restart_alt, size: 19),
                    title: const Text('Reset preferences'),
                    subtitle: const Text('Keeps projects and artwork'),
                    onTap: () async {
                      final yes = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                                title: const Text('Reset preferences?'),
                                scrollable: true,
                                content: const Text(
                                    'Restore the default appearance and workspace options. Your projects are not changed.'),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: const Text('Cancel')),
                                  FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Reset')),
                                ],
                              ));
                      if (mounted && yes == true)
                        update(const WorkspacePreferences());
                    },
                  ),
                ]),
              ],
            ),
          ))),
    );
  }
}
