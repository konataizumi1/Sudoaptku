import 'dart:convert';
import 'dart:io';

import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/engine/logic.dart';
import 'package:sudoaptku/engine/generator.dart';
import 'package:sudoaptku/engine/solver.dart';
import '../test/verify.dart';

void main(List<String> args) {
  final count = int.parse(args.first);
  final output = args.length > 1 ? args[1] : null;
  final bank = <Puzzle>[];
  final seen = <String>{};
  final watch = Stopwatch()..start();
  int failures = 0, skips = 0, checks = 0;
  for (final mode in Mode.values) {
    for (final level in Level.values) {
      final start = watch.elapsedMilliseconds;
      int accepted = 0, attempts = 0;
      while (accepted < count && attempts < count * 2000) {
        final seed = 10000000 * mode.index + 1000000 * level.index + attempts++;
        Puzzle? p;
        try {
          p = attempt(mode, seed, target: level);
        } on SearchLimit {
          skips++;
          continue;
        }
        if (p == null || !seen.add(p.solution.join())) continue;
        final decoded = Puzzle.decode(jsonDecode(jsonEncode(p.encode())));
        final grade = Logic(decoded.clues, decoded.cages).solve();
        final solver = Solver(decoded.cages);
        if (grade?.level(mode == Mode.killer) != level ||
            solver.count(decoded.clues) != 1 ||
            solver.first!.join() != decoded.solution.join()) {
          failures++;
          print('FAILED $mode $level seed $seed');
          continue;
        }
        if (output != null || accepted < 10) {
          try {
            if (referenceCount(decoded) != 1) {
              failures++;
              print('REFERENCE FAILED $seed');
              continue;
            }
            checks++;
          } on StateError {
            skips++;
            continue;
          }
        }
        bank.add(decoded);
        accepted++;
      }
      print(
        '${mode.name} ${level.name}: $accepted/$attempts in ${watch.elapsedMilliseconds - start}ms',
      );
      if (accepted < count) failures++;
    }
  }
  print(
    '${bank.length} unique boards, $checks independent counts, $skips budget skips, $failures failures, ${watch.elapsedMilliseconds}ms',
  );
  if (failures != 0) {
    exitCode = 1;
    return;
  }
  if (output != null) {
    final file = File(output)..createSync(recursive: true);
    file.writeAsStringSync(jsonEncode(bank.map((p) => p.encode()).toList()));
  }
}
