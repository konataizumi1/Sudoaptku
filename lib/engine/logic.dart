import 'model.dart';
import 'solver.dart';

enum Technique {
  naked('Naked single', 0),
  hidden('Hidden single', 1),
  sum('Cage combinations', 1),
  locked('Locked candidates', 2),
  pair('Naked pair', 2),
  matching('Cage position elimination', 2),
  hiddenPair('Hidden pair', 3),
  triple('Naked triple', 3),
  innie('Rule of 45 • innies', 3),
  outie('Rule of 45 • outies', 3),
  wing('X-Wing', 4);

  const Technique(this.label, this.rank);
  final String label;
  final int rank;
}

typedef Hint = ({int cell, int digit, String reason});

class Grade {
  final Map<Technique, int> steps = {};
  int effort = 0, peak = 0, chain = 0, longest = 0;
  void add(Technique t, int removed) {
    steps[t] = (steps[t] ?? 0) + 1;
    if (t.rank > peak) peak = t.rank;
    if (t == Technique.naked || t == Technique.hidden) {
      chain = 0;
    } else {
      chain++;
    }
    if (chain > longest) longest = chain;
    effort += 1 + t.rank * t.rank + removed ~/ 3;
  }

  // Thresholds apply only after the entire puzzle has a logical solution.
  static const classicEffort = 64, killerEffort = 222;
  Level level(bool killer) {
    if (peak >= 3 ||
        (killer &&
            peak >= 2 &&
            (steps[Technique.matching] ?? 0) >= 4 &&
            longest >= 3))
      return Level.expert;
    if (peak >= 2) return Level.hard;
    if (effort >= (killer ? killerEffort : classicEffort)) return Level.medium;
    return Level.easy;
  }
}

/// Uses only visible clues. Every successful step fixes a digit or permanently
/// removes at least one candidate, so a stalled trace can never yield a grade.
class Logic {
  final List<int> values, masks;
  final List<Cage> cages;
  final grade = Grade();
  Hint? hint;
  final List<String> _path = [];
  Logic(List<int> givens, this.cages)
    : values = givens.toList(),
      masks = candidates(givens);
  Grade? solve({bool one = false}) {
    while (values.contains(0)) {
      if (masks.contains(0) || !_step()) return null;
      if (one && hint != null) return grade;
    }
    return units.every((u) => u.map((i) => values[i]).toSet().length == 9) &&
            cages.every(
              (c) => c.combinations.contains(
                c.members.fold<int>(0, (m, i) => m | bit(values[i])),
              ),
            )
        ? grade
        : null;
  }

  bool _place(int i, int d, Technique t, [List<int>? unit]) {
    if (hint == null) {
      final index = unit == null ? -1 : units.indexOf(unit);
      final where = index < 9
          ? 'row ${index + 1}'
          : index < 18
          ? 'column ${index - 8}'
          : 'box ${index - 17}';
      final why = unit == null
          ? 'Only $d remains in this cell.'
          : 'Only this cell can hold $d in $where.';
      hint = (
        cell: i,
        digit: d,
        reason: '${{..._path, t.label}.join(" → ")}\n$why',
      );
    }
    values[i] = d;
    masks[i] = bit(d);
    for (final p in peers[i]) {
      if (values[p] == 0) masks[p] &= ~bit(d);
    }
    grade.add(t, 0);
    return true;
  }

  bool _cut(Iterable<int> group, int remove, Technique t) {
    int n = 0;
    for (final i in group) {
      if (values[i] != 0) continue;
      n += size(masks[i] & remove);
      masks[i] &= ~remove;
    }
    if (n == 0) return false;
    grade.add(t, n);
    if (hint == null) _path.add(t.label);
    return true;
  }

  bool _support(List<int> group, List<int> choices, Technique t) {
    final s = Supports(masks, group, choices, exact: t != Technique.sum);
    if (s.sets.isEmpty) return false;
    int n = 0;
    for (int k = 0; k < group.length; k++) {
      final i = group[k];
      n += size(masks[i]) - size(s.masks[k]);
      masks[i] = s.masks[k];
    }
    if (n == 0) return false;
    grade.add(t, n);
    if (hint == null) _path.add(t.label);
    return true;
  }

  bool _step() {
    for (final i in cells) {
      if (values[i] == 0 && size(masks[i]) == 1)
        return _place(i, masks[i].bitLength, Technique.naked);
    }
    for (final u in units) {
      int once = 0, many = 0;
      for (final i in u) {
        many |= once & masks[i];
        once |= masks[i];
      }
      for (final i in u) {
        final only = masks[i] & ~many;
        if (values[i] == 0 && size(only) == 1)
          return _place(i, only.bitLength, Technique.hidden, u);
      }
    }
    for (final c in cages) {
      if (_support(c.members, c.combinations, Technique.sum)) return true;
    }
    for (int k = 0; k < 27; k++) {
      final u = units[k];
      final slots = [
        for (int d = 1; d <= 9; d++)
          u.where((i) => masks[i] & bit(d) != 0).toList(),
      ];
      for (int d = 0; d < 9; d++) {
        final s = slots[d];
        if (s.length < 2 || s.length > 3) continue;
        final start = s.first;
        for (final other in [
          if (k < 18) 18 + box(start),
          if (k >= 18) ...[start ~/ 9, 9 + start % 9],
        ]) {
          if (s.every(units[other].contains) &&
              _cut(
                units[other].where((i) => !s.contains(i)),
                bit(d + 1),
                Technique.locked,
              ))
            return true;
        }
      }
      final small = u
          .where((i) => values[i] == 0 && size(masks[i]) <= 3)
          .toList();
      for (int x = 0; x < small.length; x++) {
        for (int y = 0; y < x; y++) {
          final a = small[x], b = small[y], both = masks[a] | masks[b];
          if (size(both) == 2 &&
              _cut(u.where((i) => i != a && i != b), both, Technique.pair))
            return true;
        }
      }
    }
    for (final c in cages) {
      if (_support(c.members, c.combinations, Technique.matching)) return true;
    }
    if (cages.isNotEmpty && _fortyFive()) return true;
    for (final u in units) {
      final small = u
          .where((i) => values[i] == 0 && size(masks[i]) <= 3)
          .toList();
      for (int x = 0; x < small.length; x++) {
        for (int y = 0; y < x; y++) {
          for (int z = 0; z < y; z++) {
            final a = small[x],
                b = small[y],
                c = small[z],
                three = masks[a] | masks[b] | masks[c];
            if (size(three) == 3 &&
                _cut(
                  u.where((i) => i != a && i != b && i != c),
                  three,
                  Technique.triple,
                ))
              return true;
          }
        }
      }
      for (int d = 1; d < 10; d++) {
        final pair = u.where((i) => masks[i] & bit(d) != 0).toList();
        if (pair.length != 2) continue;
        for (int e = 1; e < d; e++) {
          if (u.every((i) => (masks[i] & bit(e) != 0) == pair.contains(i)) &&
              _cut(pair, full ^ (bit(d) | bit(e)), Technique.hiddenPair))
            return true;
        }
      }
    }
    for (int d = 1; d <= 9; d++) {
      for (final axis in [0, 9]) {
        final seen = <int, int>{};
        for (int r = 0; r < 9; r++) {
          int positions = 0;
          for (int c = 0; c < 9; c++) {
            if (masks[units[axis + r][c]] & bit(d) != 0) positions |= 1 << c;
          }
          if (size(positions) != 2) continue;
          final previous = seen[positions];
          if (previous != null &&
              _cut(
                [
                  for (final p in digits[positions])
                    for (int j = 0; j < 9; j++)
                      if (j != previous && j != r) units[axis + j][p - 1],
                ],
                bit(d),
                Technique.wing,
              ))
            return true;
          seen[positions] = r;
        }
      }
    }
    return false;
  }

  bool _fortyFive() {
    for (final u in units) {
      final inside = u.toSet(), outside = <int>[];
      int remainder = 45, total = 0;
      for (final c in cages) {
        if (!c.members.any(u.contains)) continue;
        total += c.target;
        if (c.members.every(u.contains)) {
          inside.removeAll(c.members);
          remainder -= c.target;
        } else {
          outside.addAll(c.members.where((i) => !u.contains(i)));
        }
      }
      // Outies can repeat unless every pair shares a unit.
      for (final t in [Technique.innie, Technique.outie]) {
        final group = t == Technique.innie ? inside.toList() : outside;
        int sum = t == Technique.innie ? remainder : total - 45;
        group.removeWhere((i) {
          sum -= values[i];
          return values[i] != 0;
        });
        if (group.isEmpty || group.length > 4) continue;
        if (t == Technique.outie &&
            !group.every(
              (a) => group.every((b) => a == b || peers[a].contains(b)),
            ))
          continue;
        if (_support(group, Cage.choices(group.length, sum), t)) return true;
      }
    }
    return false;
  }
}
