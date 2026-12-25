import 'package:material_ui/material_ui.dart';
import '../engine/model.dart';
import '../game/game.dart';
import '../game/session.dart';
import '../release.dart';
import 'theme.dart';
import 'themes.dart';
import 'offline_stub.dart' if (dart.library.js_interop) 'offline_web.dart';

Future<(Mode, Level)?> chooseGame(BuildContext context, Game g) {
  var mode = g.puzzle.mode;
  var level = g.puzzle.level;
  return showDialog<(Mode, Level)>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => AlertDialog(
        title: const Text('New game'),
        scrollable: true,
        content: SizedBox(
          width: 330,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<Mode>(
                showSelectedIcon: false,
                segments: [
                  for (final m in Mode.values)
                    ButtonSegment(value: m, label: Text(m.title)),
                ],
                selected: {mode},
                onSelectionChanged: (v) => refresh(() => mode = v.first),
              ),
              const SizedBox(height: 14),
              Text(
                mode == Mode.killer
                    ? 'Each dashed cage must add up to its total. Digits cannot repeat within a cage.'
                    : 'Place 1–9 once in every row, column and 3 × 3 box.',
              ),
              const SizedBox(height: 14),
              for (final l in Level.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.title),
                  trailing: l == level ? const Icon(Icons.check) : null,
                  onTap: () => refresh(() => level = l),
                ),
              if (!g.complete && g.undoStack.isNotEmpty)
                const Text('Starting replaces your current game.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, (mode, level)),
            child: const Text('Start'),
          ),
        ],
      ),
    ),
  );
}

Future<Session?> settings(
  BuildContext context,
  Session s,
  VoidCallback change,
) {
  final p = s.prefs;
  return showDialog<Session>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) {
        Widget toggle(String name, bool value, ValueChanged<bool> assign) =>
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(name),
              value: value,
              onChanged: (v) {
                refresh(() => assign(v));
                change();
              },
            );
        return AlertDialog(
          title: const Text('Settings'),
          scrollable: true,
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Themes'),
                  subtitle: Text(paletteName(p.palette)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final result = await Navigator.push<(int, int)>(
                      ctx,
                      MaterialPageRoute(builder: (_) => Themes(p.palette)),
                    );
                    if (result == null || !ctx.mounted) return;
                    refresh(() {
                      p.colors = result;
                      p.dark = appearance(result).brightness == Brightness.dark;
                    });
                    change();
                  },
                ),
                ?offlineTile(s),
                toggle('Highlight peers', p.highlight, (v) => p.highlight = v),
                toggle('Matching numbers', p.matching, (v) => p.matching = v),
                toggle('Mark conflicts', p.conflicts, (v) => p.conflicts = v),
                toggle('Remove used notes', p.cleanup, (v) => p.cleanup = v),
                toggle('Cage combinations', p.viewer, (v) => p.viewer = v),
                toggle('Check against solution', p.check, (v) => p.check = v),
                if (p.check)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mistake limit'),
                    trailing: DropdownButton<int>(
                      value: p.limit,
                      items: [
                        for (final n in [0, 3, 5, 10])
                          DropdownMenuItem(
                            value: n,
                            child: Text(n == 0 ? 'Unlimited' : '$n'),
                          ),
                      ],
                      onChanged: (v) {
                        refresh(() => p.limit = v!);
                        change();
                      },
                    ),
                  ),
                const Divider(),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Statistics'),
                  subtitle: Text('Completed games and best times'),
                ),
                if (s.wins.isEmpty) const Text('No puzzles completed yet.'),
                for (final entry in s.wins.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.key),
                    trailing: Text(
                      '${entry.value}   ·   ${elapsed(s.best[entry.key]!)}',
                    ),
                  ),
                const SizedBox(height: 20),
                Text(releaseTitle, style: Theme.of(ctx).textTheme.bodySmall),
                Text(
                  releaseCodename,
                  style: Theme.of(
                    ctx,
                  ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        );
      },
    ),
  );
}
