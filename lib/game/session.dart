import 'dart:convert';
import 'dart:math';

import '../engine/model.dart';
import '../engine/logic.dart';
import '../engine/solver.dart';
import 'game.dart';

typedef Selection = (Mode, Level);
typedef Batch = Future<Puzzle?> Function(Mode, Level, int);

class Session {
  Preferences prefs = Preferences();
  Game? game;
  static const historyLimit = 4096;
  final recent = <String>{};
  final consumed = <String>{};
  final ready = <Puzzle>[];
  int cursor = Random().nextInt(1000000000);
  final wins = <String, int>{}, best = <String, int>{};
  String key(Puzzle p) => '${p.mode.name} ${p.level.name}';
  void start(Puzzle p) {
    game = Game(p);
    recent.remove(p.solution.join());
    recent.add(p.solution.join());
    if (recent.length > historyLimit) recent.remove(recent.first);
  }

  bool seen(Puzzle p) {
    final id = p.solution.join();
    return recent.contains(id) ||
        consumed.contains(id) ||
        ready.any((other) => other.solution.join() == id);
  }

  /// Never recycle a played library entry, even after it ages out of recent.
  Puzzle? take(Selection choice, Library library, Random random) {
    final bundled = library.choose(choice.$1, choice.$2, seen, random);
    if (bundled != null) {
      consumed.add(bundled.solution.join());
      return bundled;
    }
    final index = ready.indexWhere((p) => (p.mode, p.level) == choice);
    if (index < 0) return null;
    final queued = ready.removeAt(index);
    return seen(queued) ? null : queued;
  }

  // Both Expert buckets had the slowest p95 in their mode. See TESTING.md.
  static int target(Level level) => level == Level.expert ? 3 : 2;

  int available(Selection choice, Library library) =>
      ready.where((p) => (p.mode, p.level) == choice).length +
      library.puzzles
          .where((p) => (p.mode, p.level) == choice && !seen(p))
          .length;

  /// Fill only missing slots, one batch at a time, active selection first.
  Future<void> refill(
    Library library,
    Selection active,
    Batch batch,
    bool Function() cancelled,
    void Function() checkpoint, {
    Duration delay = const Duration(milliseconds: 80),
  }) async {
    final order = {
      active,
      for (final m in Mode.values)
        for (final l in Level.values) (m, l),
    };
    for (final choice in order) {
      while (!cancelled() && available(choice, library) < target(choice.$2)) {
        final next = await produce(choice, batch, cancelled, delay: delay);
        if (next == null || cancelled()) break;
        ready.add(next);
        checkpoint();
      }
    }
  }

  /// The cursor advances before dispatch, so overlapping requests cannot
  /// reuse a seed range. The shipping catalog occupies a separate range.
  Future<Puzzle?> produce(
    Selection choice,
    Batch batch,
    bool Function() cancelled, {
    int budget = 128,
    Duration delay = Duration.zero,
  }) async {
    for (int i = 0; i < budget; i++) {
      if (delay != Duration.zero) await Future<void>.delayed(delay);
      if (cancelled()) return null;
      final seed = 100000000 + cursor;
      cursor = (cursor + batchSize) % 1000000000;
      final next = await batch(choice.$1, choice.$2, seed);
      if (cancelled()) return null;
      if (next != null && (next.mode, next.level) == choice && !seen(next))
        return next;
    }
    return null;
  }

  void record() {
    final g = game;
    if (g == null || !g.complete || g.recorded) return;
    g.recorded = true;
    final k = key(g.puzzle);
    wins[k] = (wins[k] ?? 0) + 1;
    best[k] = min(best[k] ?? g.seconds, g.seconds);
  }

  String save() => jsonEncode({
    'version': 1,
    'game': game?.encode(),
    'prefs': prefs.encode(),
    'recent': recent.toList(),
    'consumed': consumed.toList(),
    'cursor': cursor,
    'ready': ready.map((p) => p.encode()).toList(),
    'wins': wins,
    'best': best,
  });
  Session();
  factory Session.load(String data) {
    require(data.length < 600000);
    final j = jsonDecode(data) as Json;
    require(j['version'] == 1);
    final s = Session()..prefs = Preferences.decode(j['prefs']);
    if (j['game'] != null) s.game = Game.decode(j['game']);
    s.recent.addAll((j['recent'] as List).cast<String>());
    require(
      s.recent.length <= historyLimit && s.recent.every((v) => v.length == 81),
    );
    s.consumed.addAll(((j['consumed'] ?? j['recent']) as List).cast<String>());
    require(
      s.consumed.length <= 1024 && s.consumed.every((v) => v.length == 81),
    );
    s.cursor = j['cursor'] ?? s.cursor;
    require(s.cursor >= 0 && s.cursor < 1000000000);
    final queued = j['ready'] as List? ?? [];
    for (final item in queued.take(24)) {
      // Discard stale cache entries independently of the active game.
      try {
        final p = Puzzle.decode(item);
        if (!s.seen(p) &&
            Logic(p.clues, p.cages).solve()?.level(p.mode == Mode.killer) ==
                p.level &&
            Solver(p.cages, 4000).count(p.clues) == 1) {
          s.ready.add(p);
        }
      } catch (_) {
        continue;
      }
    }
    s.wins.addAll(Map<String, int>.from(j['wins']));
    s.best.addAll(Map<String, int>.from(j['best']));
    require(s.wins.keys.every((k) => s.wins[k]! > 0 && (s.best[k] ?? -1) >= 0));
    return s;
  }
}

class Library {
  final List<Puzzle> puzzles;
  Library(String data)
    : puzzles = (jsonDecode(data) as List)
          .map((j) => Puzzle.decode(j))
          .toList();
  Puzzle? choose(
    Mode mode,
    Level level,
    bool Function(Puzzle) seen,
    Random random,
  ) {
    final pool =
        puzzles.where((p) => p.mode == mode && p.level == level).toList()
          ..shuffle(random);
    for (final puzzle in pool) {
      if (!seen(puzzle)) return puzzle;
    }
    return null;
  }
}
