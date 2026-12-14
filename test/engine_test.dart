import 'dart:math';
import 'package:test/test.dart';
import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/engine/solver.dart';
import 'package:sudoaptku/engine/logic.dart';
import 'package:sudoaptku/engine/generator.dart';
import '../tool/verify.dart';

const givens =
    '530070000600195000098000060800060003400803001700020006060000280000419005000080079';
const answer =
    '534678912672195348198342567859761423426853791713924856961537284287419635345286179';

void main() {
  test('Known classic solution, contradiction, ambiguous board and cutoff', () {
    final s = Solver();
    expect(s.count(grid(givens)), 1);
    expect(s.first!.join(), answer);
    expect(s.count(grid(givens)..[1] = 5), 0);
    expect(s.count(List.filled(81, 0)), 2);
    expect(
      () => Solver([], 1).count(List.filled(81, 0)),
      throwsA(isA<SearchLimit>()),
    );
    expect(digits[candidates(grid(givens))[2]], [1, 2, 4]);
    expect(Logic(grid(givens), []).solve(), isNotNull);
  });
  test('Killer target and positions reduce candidates', () {
    final v = List.filled(81, 0)..[9] = 1;
    final c = Cage(3, [0, 1]);
    expect(candidates(v, [c])[0], 0);
    v[9] = 0;
    v[27] = 1;
    expect(candidates(v, [c]).take(2), [bit(2), bit(1)]);
    expect(Solver([c]).count(grid(answer)), 0);
    final fixed = grid(answer);
    final cages = [
      Cage(8, [0, 1]),
      for (int i = 2; i < 81; i++) Cage(fixed[i], [i]),
    ];
    final s = Solver(cages);
    expect(s.count(List.filled(81, 0)), 1);
    expect(s.first, fixed);
  });
  test(
    'Reject broken targets, disconnected or overlapping groups and repeated digits',
    () {
      expect(() => Cage(2, [1, 2]), throwsFormatException);
      expect(() => Cage(5, [0, 10]), throwsFormatException);
      expect(() => Cage(5, [0, 0]), throwsFormatException);
      final s = grid(answer);
      final singles = [
        for (final i in cells) Cage(s[i], [i]),
      ];
      void reject(List<Cage> cages) => expect(
        () => Puzzle(grid(givens), s, cages, Level.easy, 1),
        throwsFormatException,
      );
      reject(singles.sublist(1));
      reject([...singles, singles.first]);
      reject([
        Cage(9, [0, 1]),
        ...singles.skip(2),
      ]);
      reject([
        Cage(25, [0, 1, 2, 3, 12, 13]),
        ...singles,
      ]);
      expect(
        () => Puzzle(grid(givens)..[1] = 9, s, [], Level.easy, 0),
        throwsFormatException,
      );
    },
  );
  test('Seeded grids, partitions and independent counts', () {
    for (int seed = 1; seed <= 30; seed++) {
      final a = solvedGrid(Random(seed));
      expect(a, solvedGrid(Random(seed)));
      final cages = partition(a, Random(seed), 40, 4);
      final p = Puzzle(List.filled(81, 0), a, cages, Level.easy, seed);
      expect(p.at.contains(null), false);
      expect(Solver(cages).count(p.clues), referenceCount(p));
    }
    for (final m in Mode.values) {
      final p = generate(m, Level.easy, 42, attempts: 100)!;
      expect(generate(m, Level.easy, 42, attempts: 100)!.encode(), p.encode());
      expect(referenceCount(p), 1);
    }
  });
}
