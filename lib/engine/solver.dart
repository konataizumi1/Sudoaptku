import 'dart:math';

import 'model.dart';

/// All possible digit sets, narrowed first by entries and then by a perfect
/// matching between digits and cells. Memoization bounds even nine-cell cages.
class Supports {
  final List<int> masks;
  final List<int> sets = [];
  Supports(
    List<int> board,
    List<int> group,
    List<int> choices, {
    bool exact = true,
  }) : masks = List.filled(group.length, 0) {
    int fixed = 0, union = 0;
    for (final i in group) {
      union |= board[i];
      if (size(board[i]) == 1) {
        if (fixed & board[i] != 0) return;
        fixed |= board[i];
      }
    }
    final seen = <int, bool>{};
    bool match(int left) {
      if (left == 0) return true;
      if (seen.containsKey(left)) return seen[left]!;
      final slot = group.length - size(left);
      var options = board[group[slot]] & left;
      var ok = false;
      while (options != 0) {
        final b = options & -options;
        options -= b;
        if (match(left ^ b)) {
          masks[slot] |= b;
          ok = true;
        }
      }
      return seen[left] = ok;
    }

    int allowed = 0;
    for (final set in choices) {
      if (set & fixed != fixed || set & union != set) continue;
      if (!exact || match(set)) {
        sets.add(set);
        allowed |= set;
      }
    }
    if (!exact) {
      for (int s = 0; s < group.length; s++) {
        final m = board[group[s]];
        masks[s] = size(m) == 1 ? m : m & allowed & ~fixed;
      }
    }
  }
}

List<int> candidates(List<int> values, [List<Cage> cages = const []]) {
  final board = [for (final v in values) v == 0 ? full : bit(v)];
  for (final i in cells) {
    if (values[i] != 0) continue;
    for (final p in peers[i]) {
      board[i] &= ~bit(values[p]);
    }
  }
  for (final cage in cages) {
    final support = Supports(board, cage.members, cage.combinations);
    for (int k = 0; k < cage.members.length; k++) {
      final i = cage.members[k];
      if (values[i] == 0) board[i] = support.masks[k];
    }
  }
  return board;
}

class SearchLimit implements Exception {}

class Solver {
  final List<Cage> cages;
  final int limit;
  Solver([this.cages = const [], this.limit = 50000]);
  int nodes = 0;
  List<int>? first;
  int count(List<int> values, {int stop = 2, Random? random}) {
    require(
      values.length == 81 && values.every((v) => v >= 0 && v <= 9) && stop > 0,
    );
    nodes = 0;
    first = null;
    return _visit(
      [for (final v in values) v == 0 ? full : bit(v)],
      stop,
      random,
    );
  }

  int _visit(List<int> board, int stop, Random? random) {
    if (++nodes > limit) throw SearchLimit();
    while (true) {
      bool changed = false;
      for (final u in units) {
        int used = 0;
        for (final i in u) {
          final m = board[i];
          if (m == 0) return 0;
          if (size(m) == 1) {
            if (used & m != 0) return 0;
            used |= m;
          }
        }
        int once = 0, multiple = 0;
        for (final i in u) {
          if (size(board[i]) == 1) continue;
          final m = board[i] & ~used;
          if (m == 0) return 0;
          if (board[i] != m) {
            changed = true;
            board[i] = m;
          }
          multiple |= once & m;
          once |= m;
        }
        if (once | used != full) return 0;
        final unique = once & ~multiple;
        if (unique != 0) {
          for (final i in u) {
            final forced = unique & board[i];
            if (forced == 0) continue;
            if (size(forced) > 1) return 0;
            if (board[i] != forced) {
              board[i] = forced;
              changed = true;
            }
          }
        }
      }
      for (final cage in cages) {
        final support = Supports(board, cage.members, cage.combinations);
        if (support.sets.isEmpty) return 0;
        for (int k = 0; k < cage.members.length; k++) {
          final i = cage.members[k];
          if (board[i] != support.masks[k]) {
            changed = true;
            board[i] = support.masks[k];
          }
        }
      }
      if (!changed) break;
    }
    int pivot = -1, best = 10;
    for (final i in cells) {
      final n = size(board[i]);
      if (n > 1 && n < best) {
        best = n;
        pivot = i;
      }
    }
    if (pivot < 0) {
      first ??= board.map((m) => m.bitLength).toList();
      return 1;
    }
    var found = 0;
    final options = digits[board[pivot]].toList();
    if (random != null) options.shuffle(random);
    for (final d in options) {
      found += _visit(board.toList()..[pivot] = bit(d), stop - found, random);
      if (found >= stop) break;
    }
    return found;
  }
}

List<int> solvedGrid(Random random) {
  final solver = Solver();
  solver.count(List.filled(81, 0), stop: 1, random: random);
  return solver.first!;
}
