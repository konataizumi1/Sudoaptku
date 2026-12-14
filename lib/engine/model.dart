enum Mode { classic, killer }

enum Level { easy, medium, hard, expert }

typedef Json = Map<String, dynamic>;
const full = 511;
const batchSize = 6;
int bit(int digit) => digit == 0 ? 0 : 1 << (digit - 1);
int size(int m) => counts[m];
final counts = List.generate(
  512,
  (m) => m.toRadixString(2).replaceAll('0', '').length,
);
final digits = List.generate(
  512,
  (m) => [
    for (int i = 1; i <= 9; i++)
      if (m & bit(i) != 0) i,
  ],
);
final sums = digits.map((list) => list.fold(0, (a, b) => a + b)).toList();
final cells = List.generate(81, (i) => i);
int box(int i) => i ~/ 27 * 3 + i % 9 ~/ 3;
final units = [
  for (int r = 0; r < 9; r++) [for (int c = 0; c < 9; c++) r * 9 + c],
  for (int c = 0; c < 9; c++) [for (int r = 0; r < 9; r++) r * 9 + c],
  for (int b = 0; b < 9; b++) cells.where((i) => box(i) == b).toList(),
];
final peers = [
  for (final i in cells)
    {...units[i ~/ 9], ...units[9 + i % 9], ...units[18 + box(i)]}..remove(i),
];
final adjacent = [
  for (final i in cells)
    [
      if (i >= 9) i - 9,
      if (i < 72) i + 9,
      if (i % 9 > 0) i - 1,
      if (i % 9 < 8) i + 1,
    ],
];

void require(bool valid) {
  if (!valid) throw const FormatException('Invalid Sudoku data');
}

List<int> grid(String s) {
  require(RegExp(r'^[0-9]{81}$').hasMatch(s) && s.length == 81);
  return s.split('').map(int.parse).toList();
}

class Cage {
  final int target;
  final List<int> members;
  final List<int> combinations;
  Cage(this.target, Iterable<int> group)
    : members = List.unmodifiable(group),
      combinations = choices(group.length, target) {
    require(
      members.isNotEmpty &&
          combinations.isNotEmpty &&
          members.every((i) => i >= 0 && i < 81),
    );
    final visited = {members.first};
    for (var i = 1; i < members.length; i++) {
      visited.addAll(
        members.where((c) => adjacent[c].any(visited.contains)).toList(),
      );
    }
    require(visited.length == members.length);
  }
  static final _choices = <int, List<int>>{};
  static List<int> choices(int length, int target) {
    if (length < 1 || length > 9 || target < 1 || target > 45) return [];
    return _choices.putIfAbsent(
      length * 50 + target,
      () => [
        for (int m = 1; m <= full; m++)
          if (size(m) == length && sums[m] == target) m,
      ],
    );
  }

  List<int> encode() => [target, ...members];
  factory Cage.decode(List l) => Cage(l.first as int, l.skip(1).cast<int>());
}

class Puzzle {
  final List<int> clues, solution;
  final List<Cage> cages;
  final Level level;
  final int seed;
  Mode get mode => cages.isEmpty ? Mode.classic : Mode.killer;
  late final List<Cage?> at = List.filled(81, null);
  Puzzle(
    List<int> givens,
    List<int> answer,
    List<Cage> groups,
    this.level,
    this.seed,
  ) : clues = List.unmodifiable(givens),
      solution = List.unmodifiable(answer),
      cages = List.unmodifiable(groups) {
    require(
      clues.length == 81 &&
          solution.length == 81 &&
          solution.every((d) => d >= 1 && d <= 9),
    );
    require(cells.every((i) => clues[i] == 0 || clues[i] == solution[i]));
    require(units.every((u) => u.map((i) => solution[i]).toSet().length == 9));
    for (final cage in cages) {
      int mask = 0;
      for (final i in cage.members) {
        require(at[i] == null);
        at[i] = cage;
        mask |= bit(solution[i]);
      }
      require(size(mask) == cage.members.length && sums[mask] == cage.target);
    }
    require(cages.isEmpty || at.every((c) => c != null));
  }
  Json encode() => {
    'g': clues.join(),
    's': solution.join(),
    'c': cages.map((c) => c.encode()).toList(),
    'l': level.index,
    'seed': seed,
  };
  factory Puzzle.decode(Json j) => Puzzle(
    grid(j['g']),
    grid(j['s']),
    (j['c'] as List).map((c) => Cage.decode(c)).toList(),
    Level.values[j['l']],
    j['seed'],
  );
}
