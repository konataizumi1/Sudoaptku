import 'dart:convert';
import 'dart:math';

import '../engine/model.dart';
import 'game.dart';

class Session {
  Preferences prefs = Preferences();
  Game? game;
  final recent = <String>[];
  final wins = <String, int>{}, best = <String, int>{};
  String key(Puzzle p) => '${p.mode.name} ${p.level.name}';
  void start(Puzzle p) {
    game = Game(p);
    recent.remove(p.solution.join());
    recent.add(p.solution.join());
    if (recent.length > 256) recent.removeAt(0);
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
    'recent': recent,
    'wins': wins,
    'best': best,
  });
  Session();
  factory Session.load(String data) {
    require(data.length < 500000);
    final j = jsonDecode(data) as Json;
    require(j['version'] == 1);
    final s = Session()..prefs = Preferences.decode(j['prefs']);
    if (j['game'] != null) s.game = Game.decode(j['game']);
    s.recent.addAll((j['recent'] as List).cast<String>());
    require(s.recent.length <= 256 && s.recent.every((v) => v.length == 81));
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
  Puzzle choose(Mode mode, Level level, List<String> recent, Random random) {
    final pool =
        puzzles.where((p) => p.mode == mode && p.level == level).toList()
          ..shuffle(random);
    final fresh = pool.where((p) => !recent.contains(p.solution.join()));
    if (fresh.isNotEmpty) return fresh.first;
    pool.sort(
      (a, b) => recent
          .indexOf(a.solution.join())
          .compareTo(recent.indexOf(b.solution.join())),
    );
    return pool.first;
  }
}
