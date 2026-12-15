import 'dart:math';
import 'package:test/test.dart';
import 'package:sudoaptku/game/session.dart';
import 'package:sudoaptku/engine/generator.dart';
import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/engine/logic.dart';

void main() {
  for (final mode in Mode.values) {
    final p = generate(mode, Level.easy, 42, attempts: 100)!;
    test('$mode checks non-conflicting mistakes and respects opt-out', () {
      final s = Session()..start(p);
      final g = s.game!;
      expect(s.prefs.limit, 3);
      final (i, d) =
          ([
            for (final cell in cells)
              if (p.clues[cell] == 0)
                for (final digit in digits[full])
                  if (digit != p.solution[cell]) (cell, digit),
          ]).firstWhere((entry) {
            g.values[entry.$1] = entry.$2;
            final valid = g.conflicts.isEmpty;
            g.values[entry.$1] = 0;
            return valid;
          });
      g.selected = i;
      g.pencil = true;
      g.enter(d, s.prefs);
      expect(g.mistakes, 0);
      g.pencil = false;
      g.enter(d, s.prefs);
      g.enter(d, s.prefs);
      expect(g.incorrect(i, s.prefs), true);
      expect(g.conflicts, isEmpty);
      g.enter(0, s.prefs);
      expect(g.mistakes, 1);
      s.prefs.check = false;
      g.enter(d, s.prefs);
      expect(g.incorrect(i, s.prefs), false);
      expect(g.mistakes, 1);
      expect(Session.load(s.save()).prefs.check, false);
      s.prefs.limit = 0;
      s.prefs.check = true;
      for (int n = 0; n < 3; n++) {
        g.enter(0, s.prefs);
        g.enter(d, s.prefs);
      }
      expect(g.failed(s.prefs), false);
      expect(g.mistakes, 4);
    });
    test('$mode undo, notes, automatic cleanup and restoration', () {
      final s = Session()..start(p);
      final g = s.game!;
      final i = g.selected;
      final other = peers[i].firstWhere((j) => p.clues[j] == 0);
      final d = p.solution[i];
      g.selected = other;
      g.pencil = true;
      g.enter(d, s.prefs);
      g.enter(d % 9 + 1, s.prefs);
      final mask = g.notes[other];
      expect(size(mask), 2);
      g.selected = i;
      g.pencil = false;
      g.enter(d, s.prefs);
      expect(g.notes[other] & bit(d), 0);
      g.undo();
      expect(g.notes[other], mask);
      expect(g.values[i], 0);
      g.seconds = 92;
      g.mistakes = 2;
      s.prefs.dark = true;
      final saved = Session.load(s.save());
      expect(saved.save(), s.save());
      saved.game!.redo();
      expect(saved.game!.notes[other] & bit(d), 0);
      saved.game!.undo();
      expect(saved.game!.notes[other], mask);
      expect(
        () => Session.load(s.save().replaceFirst('"version":1', '"version":2')),
        throwsFormatException,
      );
    });
    test('$mode input, errors, pause, limits, auto-fill and completion', () {
      final s = Session()..start(p);
      final g = s.game!;
      g.paused = true;
      g.enter(1, s.prefs);
      expect(g.values, p.clues);
      g.paused = false;
      g.fill();
      expect(g.notes[g.selected] & bit(p.solution[g.selected]), isNonZero);
      g.undo();
      expect(g.notes.every((v) => v == 0), isTrue);
      final logic = Logic(p.clues, p.cages)..solve(one: true);
      expect(logic.hint!.digit, p.solution[logic.hint!.cell]);
      expect(g.hint(), contains('Look at row'));
      final i = g.selected;
      s.prefs.check = true;
      s.prefs.limit = 3;
      for (int n = 0; n < 3; n++) {
        g.enter(p.solution[i] % 9 + 1, s.prefs);
        g.undo();
      }
      expect(g.failed(s.prefs), isTrue);
      s.prefs.limit = 0;
      for (final j in cells) {
        g.selected = j;
        if (p.clues[j] != 0) {
          g.enter(0, s.prefs);
          expect(g.values[j], p.clues[j]);
        }
        g.enter(p.solution[j], s.prefs);
      }
      expect(g.complete, isTrue);
      expect(g.conflicts, isEmpty);
      s.record();
      s.record();
      expect(s.wins.values.single, 1);
      expect(Session.load(s.save()).game!.complete, isTrue);
    });
  }
  test('Library skips recent solutions and selects only requested grades', () {
    final a = generate(Mode.classic, Level.easy, 10)!;
    final b = generate(Mode.classic, Level.easy, 20)!;
    final library = Library('[]')..puzzles.addAll([a, b]);
    expect(
      library.choose(
        Mode.classic,
        Level.easy,
        (p) => p.solution.join() == a.solution.join(),
        Random(0),
      ),
      b,
    );
  });
}
