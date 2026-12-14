import 'package:sudoaptku/engine/model.dart';

/// Independent enumerator. No production candidates, units, propagation or
/// cage choice tables. Each sum uses direct enumeration of distinct subsets.
int referenceCount(Puzzle puzzle, {int budget = 300000}) {
  final row = List.filled(9, 0),
      col = List.filled(9, 0),
      block = List.filled(9, 0);
  final board = List.filled(81, 0);
  final groups = List.filled(81, -1);
  final sets = <List<int>>[];
  final used = List.filled(puzzle.cages.length, 0);
  for (final c in puzzle.cages) {
    for (final i in c.members) {
      groups[i] = sets.length;
    }
    final options = <int>[];
    void choose(int left, int start, int remaining, int mask) {
      if (left == 0) {
        if (remaining == 0) options.add(mask);
        return;
      }
      for (int d = start; d <= 9 && d <= remaining; d++) {
        choose(left - 1, d + 1, remaining - d, mask | (1 << d));
      }
    }

    choose(c.members.length, 1, c.target, 0);
    sets.add(options);
  }
  int search(int left, int cap) {
    if (--budget < 0) throw StateError('Reference budget reached');
    if (left == 0) return 1;
    int best = 10, cell = -1, mask = 0;
    for (int i = 0; i < 81; i++) {
      if (board[i] != 0) continue;
      int free =
          1022 &
          ~(row[i ~/ 9] | col[i % 9] | block[(i ~/ 27) * 3 + (i % 9) ~/ 3]);
      if (puzzle.clues[i] != 0) free &= 1 << puzzle.clues[i];
      final g = groups[i];
      if (g >= 0) {
        int allowed = 0;
        for (final s in sets[g]) {
          if (s & used[g] == used[g]) allowed |= s;
        }
        free &= allowed & ~used[g];
      }
      if (free == 0) return 0;
      int n = 0;
      for (int m = free; m != 0; m &= m - 1) {
        n++;
      }
      if (n < best) {
        best = n;
        cell = i;
        mask = free;
        if (n == 1) break;
      }
    }
    final r = cell ~/ 9,
        c = cell % 9,
        b = r ~/ 3 * 3 + c ~/ 3,
        g = groups[cell];
    int found = 0;
    for (int d = 1; d <= 9; d++) {
      final flag = 1 << d;
      if (mask & flag == 0) continue;
      board[cell] = d;
      row[r] |= flag;
      col[c] |= flag;
      block[b] |= flag;
      if (g >= 0) used[g] |= flag;
      found += search(left - 1, cap - found);
      board[cell] = 0;
      row[r] ^= flag;
      col[c] ^= flag;
      block[b] ^= flag;
      if (g >= 0) used[g] ^= flag;
      if (found >= cap) break;
    }
    return found;
  }

  return search(81, 2);
}
