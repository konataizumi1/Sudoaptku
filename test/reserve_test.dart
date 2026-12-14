import 'dart:io';
import 'dart:math';
import 'package:test/test.dart';
import 'package:sudoaptku/engine/generator.dart';
import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/game/session.dart';
import 'verify.dart';

void main() {
  final library = Library(File('assets/puzzles.json').readAsStringSync());
  const active = (Mode.classic, Level.expert);
  final selections = [
    for (final m in Mode.values)
      for (final l in Level.values) (m, l),
  ];
  test(
    'Every bundled puzzle is reproducible and ample stock does no generation',
    () async {
      final state = Session();
      for (final p in library.puzzles) {
        expect(attempt(p.mode, p.seed, target: p.level)!.encode(), p.encode());
      }
      await state.refill(
        library,
        active,
        (_, _, _) async => fail('unnecessary work'),
        () => false,
        () => fail('unnecessary save'),
        delay: Duration.zero,
      );
      expect(state.ready, isEmpty);
    },
  );
  test(
    'Exhaust the entire bundled library and continue in all eight buckets',
    () async {
      var state = Session()..cursor = 456000;
      final solutions = <String>{};
      final rng = Random(20);
      for (final choice in selections) {
        for (int i = 0; i < 16; i++) {
          final p = state.take(choice, library, rng)!;
          expect(solutions.add(p.solution.join()), isTrue);
          state.start(p);
        }
        expect(state.take(choice, library, rng), isNull);
      }
      int saves = 0;
      Future<Puzzle?> work(Mode mode, Level level, int seed) async =>
          generate(mode, level, seed, attempts: batchSize);
      await state.refill(
        library,
        active,
        work,
        () => false,
        () => saves++,
        delay: Duration.zero,
      );
      expect(saves, 18);
      expect(state.ready.first.level, Level.expert);
      final checkpoint = state.save();
      state = Session.load(checkpoint);
      expect(state.save(), checkpoint);
      for (final choice in selections) {
        final count = Session.target(choice.$2);
        expect(state.available(choice, library), count);
        for (int i = 0; i < count; i++) {
          final p = state.take(choice, library, rng)!;
          expect((p.mode, p.level), choice);
          expect(referenceCount(p), 1);
          expect(solutions.add(p.solution.join()), isTrue);
          state.start(p);
        }
        expect(state.take(choice, library, rng), isNull);
        final extra = await state.produce(choice, work, () => false);
        expect(solutions.add(extra!.solution.join()), isTrue);
        state.start(extra);
      }
      expect(solutions.length, 154);
    },
  );
  test(
    'Bounded batches filter duplicates and wrong levels, and respect cancellation',
    () async {
      final s = Session();
      final p = library.puzzles.firstWhere((p) => (p.mode, p.level) == active);
      s.start(p);
      int calls = 0;
      final outcome = await s.produce(
        active,
        (m, l, seed) async {
          calls++;
          return calls.isOdd ? p : library.puzzles.first;
        },
        () => false,
        budget: 4,
      );
      expect(outcome, isNull);
      expect(calls, 4);
      bool cancelled = false;
      expect(
        await s.produce(active, (_, _, _) async {
          cancelled = true;
          return p;
        }, () => cancelled),
        isNull,
      );
      expect(s.game!.puzzle, p);
    },
  );
}
