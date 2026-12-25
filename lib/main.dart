import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'engine/preload.dart';
import 'engine/model.dart';
import 'game/game.dart';
import 'game/session.dart';
import 'storage.dart';
import 'ui/board.dart';
import 'ui/controls.dart';
import 'ui/dialogs.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Storage();
  final library = Library(await rootBundle.loadString('assets/puzzles.json'));
  final session = await store.read();
  if (session.game == null)
    session.start(session.take((Mode.classic, Level.easy), library, Random())!);
  runApp(Sudoaptku(session, library, store.write, recovered: store.recovered));
}

class Sudoaptku extends StatefulWidget {
  final Session session;
  final Library library;
  final Future<void> Function(Session) save;
  final bool recovered;
  final bool generateAhead;
  const Sudoaptku(
    this.session,
    this.library,
    this.save, {
    super.key,
    this.recovered = false,
    this.generateAhead = true,
  });
  @override
  State<Sudoaptku> createState() => _AppState();
}

class _AppState extends State<Sudoaptku> {
  late var palette = widget.session.prefs.palette;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Sudoaptku',
    debugShowCheckedModeBanner: false,
    themeAnimationDuration: Duration.zero,
    theme: appearance(palette),
    home: Play(widget, (colors) => setState(() => palette = colors)),
  );
}

class Play extends StatefulWidget {
  final Sudoaptku app;
  final ValueChanged<(int, int)> theme;
  const Play(this.app, this.theme, {super.key});
  @override
  State<Play> createState() => _PlayState();
}

class _PlayState extends State<Play> with WidgetsBindingObserver {
  final random = Random();
  bool waiting = false;
  late Session session = widget.app.session;
  Preferences get prefs => session.prefs;
  Game get g => session.game!;
  late final Timer timer;
  bool dialog = false, background = false, saveError = false;
  int generation = 0;
  bool get blocked => g.paused || g.complete || g.failed(prefs);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (dialog || background || blocked) return;
      setState(() => g.seconds++);
      if (g.seconds % 10 == 0) persist();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.app.recovered)
        message('Could not read the latest save. Loaded available progress.');
      persist();
      replenish();
    });
  }

  Future<void> replenish() async {
    if (!widget.app.generateAhead || waiting || background || g.paused) return;
    final id = ++generation;
    try {
      await session.refill(
        widget.app.library,
        (g.puzzle.mode, g.puzzle.level),
        preload,
        () => !mounted || id != generation || background || g.paused,
        persist,
      );
    } catch (e) {
      debugPrint('Puzzle refill interrupted: $e');
    }
  }

  Future<void> startGame(Selection choice) async {
    final id = ++generation;
    var next = session.take(choice, widget.app.library, random);
    if (next == null) {
      setState(() => waiting = true);
      try {
        next = await session.produce(
          choice,
          preload,
          () => !mounted || id != generation || background,
        );
      } catch (e) {
        debugPrint('Puzzle generation interrupted: $e');
      } finally {
        if (mounted) setState(() => waiting = false);
      }
    }
    if (!mounted || id != generation || background) return;
    if (next == null) {
      message('No new verified puzzle yet. Please try again.');
      return;
    }
    session.start(next);
    replenish();
  }

  @override
  void dispose() {
    timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    background = state != AppLifecycleState.resumed;
    if (background) {
      generation++;
      persist();
    } else {
      replenish();
    }
  }

  Future<void> persist() async {
    try {
      await widget.app.save(session);
      saveError = false;
    } catch (_) {
      if (mounted && !saveError) {
        saveError = true;
        message('Saving failed. Check local storage.');
      }
    }
  }

  void update() {
    setState(session.record);
    persist();
  }

  void message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 5),
          showCloseIcon: true,
        ),
      );
  }

  void select(int i) {
    if (!blocked) setState(() => g.selected = i);
  }

  void input(int d) {
    if (blocked) return;
    g.enter(d, prefs);
    update();
  }

  Future<void> action(String name) async {
    if (dialog) return;
    if ([
      'New game',
      'Settings',
      'Restart',
      'Sums',
      'Fill notes',
    ].contains(name)) {
      dialog = true;
      try {
        switch (name) {
          case 'New game':
            final choice = await chooseGame(context, g);
            if (choice == null || !mounted) return;
            await startGame(choice);
          case 'Settings':
            final restored = await settings(context, session, () {
              widget.theme(prefs.palette);
              update();
            });
            if (restored != null && mounted) {
              generation++;
              session = restored;
              widget.theme(prefs.palette);
              replenish();
            }
          case 'Sums':
            final c = g.puzzle.at[g.selected]!;
            final options = g.combinations();
            await showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text('Sum ${c.target}  ·  ${c.members.length} cells'),
                scrollable: true,
                content: Text(
                  options.isEmpty
                      ? 'No valid combinations.'
                      : options.map((m) => digits[m].join(' + ')).join('\n'),
                  style: const TextStyle(fontSize: 20, height: 1.6),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          default:
            final restart = name == 'Restart';
            final yes = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(restart ? 'Restart puzzle?' : 'Fill notes?'),
                content: Text(
                  restart
                      ? 'Clear all entries, notes, mistakes and elapsed time.'
                      : 'Replace your notes with all available candidates. You can undo this.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(name),
                  ),
                ],
              ),
            );
            if (yes == true) {
              if (restart) {
                session.start(g.puzzle);
              } else {
                g.fill();
              }
            }
        }
      } finally {
        dialog = false;
      }
    } else if (name == 'Pause' && !g.complete && !g.failed(prefs)) {
      g.paused = !g.paused;
      if (!g.paused) replenish();
    } else if (!blocked) {
      switch (name) {
        case 'Undo':
          g.undo();
        case 'Redo':
          g.redo();
        case 'Erase':
          g.enter(0, prefs);
        case 'Notes':
          g.pencil = !g.pencil;
        case 'Hint':
          message(g.hint());
      }
    }
    if (mounted) update();
  }

  String get mistakeCount =>
      prefs.limit == 0 ? '${g.mistakes}' : '${g.mistakes}/${prefs.limit}';

  Widget finished() {
    final paused = g.paused && !g.failed(prefs);
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              paused
                  ? 'Paused'
                  : g.complete
                  ? 'Puzzle solved'
                  : 'Game over',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(description(g.puzzle)),
            const SizedBox(height: 10),
            Text(
              '${elapsed(g.seconds)}${prefs.check ? '  ·  $mistakeCount mistakes' : ''}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 26),
            FilledButton(
              onPressed: () => action(paused ? 'Pause' : 'New game'),
              child: Text(paused ? 'Resume' : 'New game'),
            ),
            if (!g.complete)
              TextButton(
                onPressed: () => action('Restart'),
                child: const Text('Restart'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (waiting) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('Checking a fresh puzzle…'),
              TextButton(
                onPressed: () => generation++,
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Focus(
          autofocus: true,
          onKeyEvent: (_, e) => dialog
              ? KeyEventResult.ignored
              : handleKey(e, g, input, select, action),
          child: Column(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16, right: 4),
                    child: Row(
                      children: [
                        const Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Sudoaptku',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.8,
                              ),
                            ),
                          ),
                        ),
                        if (!g.complete)
                          TextButton.icon(
                            onPressed: () => action('New game'),
                            icon: const Icon(Icons.add, size: 19),
                            label: const Text('New game'),
                          ),
                        IconButton(
                          tooltip: 'Settings',
                          onPressed: () => action('Settings'),
                          icon: const Icon(Icons.settings_outlined),
                        ),
                        if (!g.complete)
                          PopupMenuButton<String>(
                            tooltip: 'Game options',
                            onSelected: action,
                            itemBuilder: (_) => [
                              if (!blocked)
                                const PopupMenuItem(
                                  value: 'Fill notes',
                                  child: Text('Fill notes'),
                                ),
                              const PopupMenuItem(
                                value: 'Restart',
                                child: Text('Restart'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: blocked
                    ? finished()
                    : LayoutBuilder(
                        builder: (ctx, b) {
                          final w = max(1.0, b.maxWidth - 24), h = b.maxHeight;
                          final wide = w >= 495 && (w > h * 1.15 || w >= 850);
                          final gap = wide ? min(44.0, w * .04) : 0.0;
                          final pad = wide ? min(302.0, w * .36) : 0.0;
                          final side = wide
                              ? max(
                                  230.0,
                                  min(
                                    min(w - pad - gap, 660.0),
                                    h - (h < 320 ? 10 : 24),
                                  ),
                                )
                              : max(min(w, 260.0), min(min(w, 585.0), h - 206));
                          final board = SizedBox.square(
                            dimension: side,
                            child: Board(g, prefs, select),
                          );
                          final controls = Controls(
                            g,
                            wide,
                            prefs.viewer && g.puzzle.mode == Mode.killer,
                            input,
                            action,
                          );
                          final info = Row(
                            children: [
                              Expanded(
                                child: FittedBox(
                                  alignment: Alignment.centerLeft,
                                  fit: BoxFit.scaleDown,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        description(g.puzzle),
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (prefs.check)
                                        Text(
                                          '$mistakeCount mistakes',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: g.mistakes == 0
                                                ? null
                                                : Theme.of(
                                                    context,
                                                  ).colorScheme.error,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              Text(
                                elapsed(g.seconds),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Pause',
                                onPressed: () => action('Pause'),
                                icon: const Icon(Icons.pause_rounded, size: 21),
                              ),
                            ],
                          );
                          final height = wide
                              ? max(side, min(288.0, h))
                              : side + 198;
                          return Center(
                            child: SingleChildScrollView(
                              child: SizedBox(
                                height: height,
                                width: wide ? side + gap + pad : side,
                                child: wide
                                    ? Row(
                                        children: [
                                          board,
                                          SizedBox(width: gap),
                                          SizedBox(
                                            width: pad,
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                info,
                                                const Divider(height: 14),
                                                SizedBox(
                                                  height: min(height - 68, 336),
                                                  child: controls,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        children: [
                                          info,
                                          board,
                                          SizedBox(
                                            height: size.height < 650 ? 6 : 14,
                                          ),
                                          SizedBox(
                                            height: 132,
                                            child: controls,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
