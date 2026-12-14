import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/engine/logic.dart';
import 'package:sudoaptku/engine/generator.dart';
import 'package:sudoaptku/engine/solver.dart';

void main(List<String> args) {
  for (final mode in Mode.values) {
    final clock = Stopwatch()..start();
    final scores = <int, List<int>>{};
    final dist = <String, int>{};
    for (int seed = 1; seed <= int.parse(args.first); seed++) {
      try {
        final p = attempt(mode, seed);
        if (p == null) continue;
        final g = Logic(p.clues, p.cages).solve()!;
        (scores[g.peak] ??= []).add(g.effort);
        dist.update(p.level.name, (n) => n + 1, ifAbsent: () => 1);
      } on SearchLimit {
        continue;
      }
    }
    print('$mode $dist in ${clock.elapsedMilliseconds}ms');
    for (final e in scores.entries) {
      final a = e.value..sort();
      print(
        'rank ${e.key} n=${a.length} scores ${[
          for (final d in [0, .25, .5, .75, 1]) a[((a.length - 1) * d).round()],
        ]}',
      );
    }
  }
}
