import 'dart:math';

import 'model.dart';
import 'solver.dart';
import 'logic.dart';

List<Cage> partition(List<int> answer, Random rng, int goal, int maximum) {
  final groups = [
    for (final i in cells) [i],
  ];
  final edges = [
    for (final i in cells)
      for (final j in adjacent[i])
        if (i < j) (i, j),
  ]..shuffle(rng);
  final byCell = groups.toList();
  for (final (i, j) in edges) {
    if (groups.length <= goal) break;
    final a = byCell[i], b = byCell[j];
    if (a == b || a.length + b.length > maximum) continue;
    final merged = [...a, ...b];
    if (merged.map((i) => answer[i]).toSet().length != merged.length) continue;
    a.addAll(b);
    for (final p in b) {
      byCell[p] = a;
    }
    groups.remove(b);
  }
  return [
    for (final g in groups)
      Cage(g.fold<int>(0, (n, i) => n + answer[i]), g..sort()),
  ];
}

Puzzle? attempt(Mode mode, int seed, {Level? target}) {
  final rng = Random(seed);
  final solution = solvedGrid(rng);
  final givens = List.filled(81, 0);
  List<Cage> cages = [];
  if (mode == Mode.classic) {
    givens.setAll(0, solution);
    final minimum = switch (target) {
      Level.easy => 36 + rng.nextInt(6),
      Level.medium => 26 + rng.nextInt(5),
      _ => 23 + rng.nextInt(5),
    };
    int count = 81;
    for (final i in cells.toList()..shuffle(rng)) {
      final old = givens[i];
      givens[i] = 0;
      if (Solver([], 4000).count(givens) != 1) {
        givens[i] = old;
      } else if (--count <= minimum) {
        break;
      }
    }
  } else {
    final goal = switch (target) {
      Level.easy => 40 + rng.nextInt(5),
      Level.medium => 35 + rng.nextInt(5),
      _ => 30 + rng.nextInt(9),
    };
    cages = partition(solution, rng, goal, goal > 39 ? 3 : 4);
  }
  final grade = Logic(givens, cages).solve();
  if (grade == null) return null;
  final level = grade.level(cages.isNotEmpty);
  if (target != null && target != level) return null;
  if (Solver(cages, 4000).count(givens) != 1) return null;
  return Puzzle(givens, solution, cages, level, seed);
}

Puzzle? generate(Mode mode, Level level, int seed, {int attempts = 20}) {
  for (int i = 0; i < attempts; i++) {
    try {
      final p = attempt(mode, seed + i, target: level);
      if (p != null) return p;
    } on SearchLimit {
      continue;
    }
  }
  return null;
}
