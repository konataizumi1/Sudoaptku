import 'dart:io';
import 'package:test/test.dart';
import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/engine/logic.dart';
import 'package:sudoaptku/game/session.dart';
import 'verify.dart';

void main() {
  test(
    'Library is independently unique, logically solvable and correctly graded',
    () {
      final bank = Library(File('assets/puzzles.json').readAsStringSync());
      final seen = <String>{};
      for (final mode in Mode.values) {
        for (final level in Level.values) {
          final pool = bank.puzzles.where(
            (p) => p.mode == mode && p.level == level,
          );
          expect(pool, isNotEmpty);
          for (final p in pool) {
            expect(seen.add(p.solution.join()), isTrue);
            expect(referenceCount(p), 1);
            final logic = Logic(p.clues, p.cages);
            expect(logic.solve()?.level(mode == Mode.killer), level);
            expect(logic.values, p.solution);
          }
        }
      }
    },
  );
}
